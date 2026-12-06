import '../../domain/entities/enums.dart';
import '../../domain/entities/provider_models.dart';
import '../../domain/repositories/repositories.dart';
import '../../domain/services/ai_contracts.dart';

/// Adapter representing native OS on-device speech recognition.
///
/// Unlike chunked Cloud HTTP providers, OS speech recognition streams directly
/// via [PlatformBridgeRepository.startOnDeviceSpeech] and pushes hypotheses
/// back through [NativeSpeechResultEvent].
class OnDeviceSpeechProvider implements SpeechProvider {
  OnDeviceSpeechProvider({required this.platformBridge});

  final PlatformBridgeRepository platformBridge;

  @override
  ProviderType get type => ProviderType.onDeviceNative;

  @override
  Future<SpeechRecognitionResult> transcribeChunk(
    SpeechRecognitionRequest request, {
    required ProviderConfig config,
    String? apiKeyOrToken,
  }) async {
    throw const AiProviderException(
      category: MatnbebinErrorCategory.osUnsupported,
      message:
          'On-device speech uses native streaming events rather than chunked REST calls.',
    );
  }

  @override
  Future<ProviderTestResult> testConnection({
    required ProviderConfig config,
    String? apiKeyOrToken,
  }) async {
    final sw = Stopwatch()..start();
    try {
      final caps = await platformBridge.getCapabilities();
      sw.stop();
      return ProviderTestResult(
        success: caps.supportsOnDeviceSpeech,
        latencyMs: sw.elapsedMilliseconds,
        errorMessage: caps.supportsOnDeviceSpeech
            ? null
            : 'Device/OS reports limited on-device speech recognition.',
      );
    } catch (e) {
      sw.stop();
      return ProviderTestResult(
        success: false,
        latencyMs: sw.elapsedMilliseconds,
        errorMessage: e.toString(),
      );
    }
  }
}
