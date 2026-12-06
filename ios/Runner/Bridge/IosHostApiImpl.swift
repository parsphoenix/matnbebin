import AVFoundation
import AVKit
import Foundation
import Speech
import UIKit

/// Implements Pigeon's MatnbebinHostApi honestly for Apple iOS.
final class IosHostApiImpl: NSObject, MatnbebinHostApi {
    private let audioManager: IosAudioAndSpeechManager
    private let pipController = PipSubtitleController()
    private var flutterApi: MatnbebinFlutterApi?

    #if canImport(ActivityKit)
    private var liveActivityStorage: Any?
    #endif

    init(audioManager: IosAudioAndSpeechManager) {
        self.audioManager = audioManager
        super.init()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleThermalChanged),
            name: ProcessInfo.thermalStateDidChangeNotification,
            object: nil
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    func attachFlutterApi(_ api: MatnbebinFlutterApi) {
        self.flutterApi = api
        audioManager.attachFlutterApi(api)
    }

    func getPlatformCapabilities() async throws -> PlatformCapabilitiesPigeon {
        let pipSupported = AVPictureInPictureController.isPictureInPictureSupported()
        let liveActivitySupported: Bool
        if #available(iOS 16.1, *) {
            liveActivitySupported = true
        } else {
            liveActivitySupported = false
        }

        let onDeviceSpeechSupported = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))?.supportsOnDeviceRecognition ?? false

        return PlatformCapabilitiesPigeon(
            supportsSystemAudioCapture: true, // via user-initiated ReplayKit Broadcast
            supportsOverlay: false, // iOS strictly prohibits overlays above other apps
            supportsAppSwitchDetection: false, // iOS does not expose active third-party app
            supportsPlaybackStateDetection: false,
            supportsOnDeviceSpeech: onDeviceSpeechSupported,
            supportsPipSubtitles: pipSupported,
            supportsLiveActivity: liveActivitySupported,
            osVersionLabel: "iOS \(UIDevice.current.systemVersion)",
            androidSdkInt: nil,
            limitationSummary: "iOS does not allow floating overlays over third-party apps or silent background audio capture. Use ReplayKit Screen Broadcast with Picture-in-Picture, Live Activities, or In-App Live Mode."
        )
    }

    func getPermissionStatus() async throws -> PermissionStatusPigeon {
        let micStatus = AVAudioSession.sharedInstance().recordPermission
        let speechStatus = SFSpeechRecognizer.authorizationStatus()
        return PermissionStatusPigeon(
            microphoneGranted: micStatus == .granted,
            overlayGranted: false,
            notificationGranted: true,
            usageStatsGranted: false,
            notificationListenerGranted: false,
            speechRecognitionGranted: speechStatus == .authorized,
            mediaProjectionReady: true
        )
    }

    func requestMicrophonePermission() async throws -> Bool {
        await withCheckedContinuation { continuation in
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    func requestNotificationPermission() async throws -> Bool {
        true
    }

    func requestOverlayPermission() async throws -> Bool {
        // Unsupported on iOS; never fabricate.
        false
    }

    func openUsageStatsSettings() async throws {
        try await openAppSettings()
    }

    func openNotificationListenerSettings() async throws {
        try await openAppSettings()
    }

    @MainActor
    func openAppSettings() async throws {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            await UIApplication.shared.open(url)
        }
    }

    @MainActor
    func openExternalUrl(url: String) async throws {
        if let target = URL(string: url) {
            await UIApplication.shared.open(target)
        }
    }

    func setAutoStartMonitoring(enabled: Bool) async throws {
        // iOS does not allow third-party background MediaSession listeners.
    }

    func setMinimumMediaVolume() async throws -> Bool {
        false
    }

    func startAudioCapture(config: CaptureConfigPigeon) async throws -> Bool {
        let granted = try await requestMicrophonePermission()
        if config.sourceMode == "microphone" && !granted {
            return false
        }
        return audioManager.startCapture(
            sourceMode: config.sourceMode,
            preferredLanguage: config.preferredLanguageCode,
            preferOnDeviceSpeech: config.preferOnDeviceSpeech
        )
    }

    func stopAudioCapture() async throws {
        audioManager.stopCapture()
        #if canImport(ActivityKit)
        if #available(iOS 16.1, *), let coord = liveActivityStorage as? LiveActivityCoordinator {
            await coord.end()
        }
        #endif
    }

    func pauseAudioCapture() async throws {
        audioManager.pauseCapture()
    }

    func resumeAudioCapture() async throws {
        audioManager.resumeCapture()
    }

    func showOverlay(config: OverlayConfigPigeon) async throws {
        // iOS prohibits overlays above third-party apps; notify caller honestly.
        try? await flutterApi?.onNativeError(
            errorCode: "overlay_restricted",
            message: "iOS prohibits drawing overlays over third-party apps."
        )
    }

    func updateOverlayConfig(config: OverlayConfigPigeon) async throws {}

    @MainActor
    func updateOverlaySubtitle(subtitle: OverlaySubtitlePigeon) async throws {
        pipController.updateSubtitle(subtitle)
    }

    @MainActor
    func hideOverlay() async throws {
        pipController.stop()
    }

    func showAppSwitchPromptOverlay(prompt: AppSwitchPromptPigeon) async throws {}

    @MainActor
    func showIosBroadcastPicker() async throws {
        audioManager.presentBroadcastPicker()
    }

    @MainActor
    func startIosPipSubtitles(config: OverlayConfigPigeon) async throws -> Bool {
        pipController.start(config: config)
    }

    @MainActor
    func stopIosPipSubtitles() async throws {
        pipController.stop()
    }

    @MainActor
    func updateIosLiveActivity(subtitle: OverlaySubtitlePigeon) async throws {
        pipController.updateSubtitle(subtitle)
        #if canImport(ActivityKit)
        if #available(iOS 16.1, *) {
            let coord: LiveActivityCoordinator
            if let existing = liveActivityStorage as? LiveActivityCoordinator {
                coord = existing
            } else {
                coord = LiveActivityCoordinator()
                liveActivityStorage = coord
            }
            await coord.update(subtitle: subtitle)
        }
        #endif
    }

    func startOnDeviceSpeech(languageTag: String?) async throws {
        let auth = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
        if auth != .authorized {
            try? await flutterApi?.onNativeError(
                errorCode: "permission_denied",
                message: "Speech recognition permission was declined."
            )
            return
        }
        audioManager.startSpeechSession(languageTag: languageTag)
    }

    func stopOnDeviceSpeech() async throws {
        audioManager.stopOnDeviceSpeech()
    }

    func getDeviceHealth() async throws -> DeviceHealthPigeon {
        let thermal = mapThermalState(ProcessInfo.processInfo.thermalState)
        let lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        let memMb = Int64(ProcessInfo.processInfo.physicalMemory / (1024 * 1024))
        return DeviceHealthPigeon(
            thermalState: thermal,
            isLowPowerMode: lowPower,
            availableMemoryMb: memMb
        )
    }

    @objc private func handleThermalChanged() {
        let level = mapThermalState(ProcessInfo.processInfo.thermalState)
        Task { @MainActor in
            try? await flutterApi?.onThermalStateChanged(thermalState: level)
        }
    }

    private func mapThermalState(_ state: ProcessInfo.ThermalState) -> String {
        switch state {
        case .nominal:
            return "nominal"
        case .fair:
            return "fair"
        case .serious:
            return "serious"
        case .critical:
            return "critical"
        @unknown default:
            return "nominal"
        }
    }
}
