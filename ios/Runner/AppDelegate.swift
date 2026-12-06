import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let pcmStreamHandler = IosPcmStreamHandler()
  private lazy var audioManager = IosAudioAndSpeechManager(pcmStreamHandler: pcmStreamHandler)
  private lazy var hostApi = IosHostApiImpl(audioManager: audioManager)

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let messenger = engineBridge.applicationRegistrar.messenger()
    MatnbebinHostApiSetup.setUp(binaryMessenger: messenger, api: hostApi)

    let flutterApi = MatnbebinFlutterApi(binaryMessenger: messenger)
    hostApi.attachFlutterApi(flutterApi)

    let audioChannel = FlutterEventChannel(
      name: "com.matnbebin/audio_pcm_stream",
      binaryMessenger: messenger
    )
    audioChannel.setStreamHandler(pcmStreamHandler)
  }
}
