import AVFoundation
import Flutter
import ReplayKit
import Speech
import UIKit

/// Streams 16 kHz PCM16 mono audio frames to Flutter via EventChannel.
final class IosPcmStreamHandler: NSObject, FlutterStreamHandler {
    private var eventSink: FlutterEventSink?

    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        self.eventSink = events
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        self.eventSink = nil
        return nil
    }

    func emit(_ data: Data) {
        guard let sink = eventSink, !data.isEmpty else { return }
        let typed = FlutterStandardTypedData(bytes: data)
        DispatchQueue.main.async {
            sink(typed)
        }
    }
}

/// Manages iOS audio capture (AVAudioEngine mic + ReplayKit App Group IPC)
/// and on-device SFSpeechRecognizer streaming.
final class IosAudioAndSpeechManager: NSObject {
    private let ringBuffer = AppGroupAudioRingBuffer()
    private let pcmStreamHandler: IosPcmStreamHandler
    private var flutterApi: MatnbebinFlutterApi?

    private var audioEngine: AVAudioEngine?
    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    private var isCapturing = false
    private var isPaused = false
    private var useReplayKit = false
    private var preferOnDeviceSpeech = false
    private var darwinObserverRegistered = false

    init(pcmStreamHandler: IosPcmStreamHandler) {
        self.pcmStreamHandler = pcmStreamHandler
        super.init()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAudioInterruption(_:)),
            name: AVAudioSession.interruptionNotification,
            object: nil
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        unregisterDarwinObserver()
    }

    func attachFlutterApi(_ api: MatnbebinFlutterApi) {
        self.flutterApi = api
    }

    func startCapture(
        sourceMode: String,
        preferredLanguage: String?,
        preferOnDeviceSpeech: Bool
    ) -> Bool {
        stopCapture()
        self.preferOnDeviceSpeech = preferOnDeviceSpeech
        self.useReplayKit = (sourceMode == "replayKit" || sourceMode == "systemPlayback")
        self.isPaused = false

        if useReplayKit {
            ringBuffer.reset()
            registerDarwinObserver()
            isCapturing = true
            if preferOnDeviceSpeech {
                startSpeechSession(languageTag: preferredLanguage)
            }
            notifyCaptureState("started")
            return true
        }

        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.mixWithOthers, .defaultToSpeaker])
            try session.setActive(true)
        } catch {
            notifyError("permission_denied", "Audio session setup failed: \(error.localizedDescription)")
            return false
        }

        let engine = AVAudioEngine()
        let inputNode = engine.inputNode
        let inputFormat = inputNode.outputFormat(forBus: 0)
        guard let targetFormat = AVAudioFormat(
            commonFormat: .pcmFormatInt16,
            sampleRate: 16000,
            channels: 1,
            interleaved: true
        ), let converter = AVAudioConverter(from: inputFormat, to: targetFormat) else {
            notifyError("os_unsupported", "Failed to initialize 16 kHz audio converter.")
            return false
        }

        if preferOnDeviceSpeech {
            startSpeechSession(languageTag: preferredLanguage)
        }

        inputNode.installTap(onBus: 0, bufferSize: 1600, format: inputFormat) { [weak self] buffer, _ in
            guard let self = self, self.isCapturing, !self.isPaused else { return }

            if let req = self.recognitionRequest {
                req.append(buffer)
            }

            let ratio = targetFormat.sampleRate / max(inputFormat.sampleRate, 1)
            let outCapacity = AVAudioFrameCount(Double(buffer.frameLength) * ratio) + 16
            guard let outBuf = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: outCapacity) else {
                return
            }

            var error: NSError?
            var inputConsumed = false
            converter.convert(to: outBuf, error: &error) { _, outStatus in
                if inputConsumed {
                    outStatus.pointee = .noDataNow
                    return nil
                }
                inputConsumed = true
                outStatus.pointee = .haveData
                return buffer
            }

            if error == nil, let chPtr = outBuf.int16ChannelData?[0] {
                let byteLen = Int(outBuf.frameLength) * 2
                let data = Data(bytes: chPtr, count: byteLen)
                self.pcmStreamHandler.emit(data)
            }
        }

        do {
            try engine.start()
            audioEngine = engine
            isCapturing = true
            notifyCaptureState("started")
            return true
        } catch {
            notifyError("permission_denied", "AVAudioEngine failed: \(error.localizedDescription)")
            return false
        }
    }

    func pauseCapture() {
        isPaused = true
    }

    func resumeCapture() {
        isPaused = false
    }

    func stopCapture() {
        isCapturing = false
        isPaused = false
        unregisterDarwinObserver()
        audioEngine?.inputNode.removeTap(onBus: 0)
        audioEngine?.stop()
        audioEngine = nil
        stopOnDeviceSpeech()
    }

    func startSpeechSession(languageTag: String?) {
        stopOnDeviceSpeech()
        let locale = languageTag.flatMap { Locale(identifier: $0) } ?? Locale(identifier: "en-US")
        guard let recognizer = SFSpeechRecognizer(locale: locale), recognizer.isAvailable else {
            notifyError("os_unsupported", "Apple SFSpeechRecognizer is not available for \(locale.identifier).")
            return
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        if recognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        }

        speechRecognizer = recognizer
        recognitionRequest = request
        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            guard let self = self else { return }
            if let result = result {
                let text = result.bestTranscription.formattedString.trimmingCharacters(in: .whitespacesAndNewlines)
                if !text.isEmpty {
                    let isFinal = result.isFinal
                    Task { @MainActor in
                        try? await self.flutterApi?.onNativeSpeechResult(
                            text: text,
                            languageCode: locale.language.languageCode?.identifier,
                            confidence: isFinal ? 0.88 : 0.72,
                            isFinal: isFinal
                        )
                    }
                }
            }
            if error != nil {
                self.stopOnDeviceSpeech()
            }
        }
    }

    func stopOnDeviceSpeech() {
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionRequest = nil
        recognitionTask = nil
        speechRecognizer = nil
    }

    @MainActor
    func presentBroadcastPicker() {
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }),
              let rootView = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController?.view else {
            return
        }

        let picker = RPSystemBroadcastPickerView(frame: CGRect(x: 0, y: 0, width: 44, height: 44))
        picker.preferredExtension = "com.matnbebin.matnbebin.BroadcastExtension"
        picker.showsMicrophoneButton = false
        picker.alpha = 0.01
        rootView.addSubview(picker)

        for subview in picker.subviews {
            if let button = subview as? UIButton {
                button.sendActions(for: .touchUpInside)
                break
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            picker.removeFromSuperview()
        }
    }

    private func handleReplayKitChunkNotification() {
        guard isCapturing, !isPaused, useReplayKit else { return }
        let pcm = ringBuffer.readAvailablePcm()
        guard !pcm.isEmpty else { return }
        pcmStreamHandler.emit(pcm)

        if let req = recognitionRequest,
           let format = AVAudioFormat(
               commonFormat: .pcmFormatInt16,
               sampleRate: 16000,
               channels: 1,
               interleaved: true
           ) {
            let frames = AVAudioFrameCount(pcm.count / 2)
            if let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) {
                buf.frameLength = frames
                pcm.withUnsafeBytes { raw in
                    if let src = raw.baseAddress, let dst = buf.int16ChannelData?[0] {
                        memcpy(dst, src, Int(frames) * 2)
                    }
                }
                req.append(buf)
            }
        }
    }

    private func registerDarwinObserver() {
        guard !darwinObserverRegistered else { return }
        let observer = Unmanaged.passUnretained(self).toOpaque()
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            observer,
            { _, observerPtr, _, _, _ in
                guard let ptr = observerPtr else { return }
                let mgr = Unmanaged<IosAudioAndSpeechManager>.fromOpaque(ptr).takeUnretainedValue()
                mgr.handleReplayKitChunkNotification()
            },
            AppGroupAudioRingBuffer.darwinNotificationName,
            nil,
            .deliverImmediately
        )
        darwinObserverRegistered = true
    }

    private func unregisterDarwinObserver() {
        guard darwinObserverRegistered else { return }
        let observer = Unmanaged.passUnretained(self).toOpaque()
        CFNotificationCenterRemoveObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            observer,
            CFNotificationName(AppGroupAudioRingBuffer.darwinNotificationName),
            nil
        )
        darwinObserverRegistered = false
    }

    @objc private func handleAudioInterruption(_ notification: Notification) {
        guard let info = notification.userInfo,
              let typeRaw = info[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeRaw) else {
            return
        }
        if type == .began {
            isPaused = true
        } else if type == .ended {
            isPaused = false
        }
    }

    private func notifyError(_ code: String, _ message: String) {
        Task { @MainActor in
            try? await flutterApi?.onNativeError(errorCode: code, message: message)
        }
    }

    private func notifyCaptureState(_ state: String) {
        Task { @MainActor in
            try? await flutterApi?.onCaptureStateChanged(state: state)
        }
    }
}
