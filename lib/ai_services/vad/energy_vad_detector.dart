import 'dart:math';
import 'dart:typed_data';

import '../../domain/entities/enums.dart';
import '../../domain/services/ai_contracts.dart';

/// Lightweight energy-based Voice Activity Detector with adaptive noise floor,
/// hangover smoothing, and source-aware digital playback calibration.
class EnergyVadDetector {
  EnergyVadDetector({
    this.initialNoiseFloor = 95.0,
    this.speechMarginFactor = 1.9,
    this.minAbsoluteRms = 115.0,
    this.maxNoiseFloor = 550.0,
    this.hangoverFrames = 5,
  }) : _noiseFloor = initialNoiseFloor;

  /// Calibrated detector tuned for either clean digital playback or microphone.
  factory EnergyVadDetector.forSourceMode(AudioSourceMode mode) {
    if (mode == AudioSourceMode.systemPlayback) {
      // Digital internal capture has near-zero ambient mic hiss; keeping a low
      // threshold ensures even very quiet/low-volume playback is picked up cleanly.
      return EnergyVadDetector(
        initialNoiseFloor: 3.0,
        speechMarginFactor: 1.6,
        minAbsoluteRms: 4.5,
        maxNoiseFloor: 35.0,
        hangoverFrames: 7,
      );
    }
    return EnergyVadDetector(
      initialNoiseFloor: 95.0,
      speechMarginFactor: 1.9,
      minAbsoluteRms: 115.0,
      maxNoiseFloor: 550.0,
      hangoverFrames: 5,
    );
  }

  final double initialNoiseFloor;
  final double speechMarginFactor;
  final double minAbsoluteRms;
  final double maxNoiseFloor;
  final int hangoverFrames;

  double _noiseFloor;
  int _consecutiveZeroFrames = 0;
  int _hangoverRemaining = 0;

  /// Current tracked background noise RMS level.
  double get noiseFloor => _noiseFloor;

  /// Number of consecutive all-zero buffers (useful for detecting DRM/blocked capture).
  int get consecutiveZeroFrames => _consecutiveZeroFrames;

  /// Resets adaptive tracking when starting a new capture session.
  void reset() {
    _noiseFloor = initialNoiseFloor;
    _consecutiveZeroFrames = 0;
    _hangoverRemaining = 0;
  }

  /// Evaluates a raw 16-bit PCM mono buffer.
  VadDecision evaluatePcm16(Uint8List pcmBytes) {
    if (pcmBytes.length < 2) {
      _hangoverRemaining = 0;
      return VadDecision(
        hasSpeech: false,
        rmsEnergy: 0,
        noiseFloor: _noiseFloor,
        isAllZeroSilence: true,
      );
    }

    final byteData = ByteData.sublistView(pcmBytes);
    final sampleCount = pcmBytes.length ~/ 2;
    var sumSquares = 0.0;
    var maxAbs = 0;

    for (var i = 0; i < sampleCount; i++) {
      final sample = byteData.getInt16(i * 2, Endian.little);
      final absVal = sample < 0 ? -sample : sample;
      if (absVal > maxAbs) maxAbs = absVal;
      sumSquares += sample * sample;
    }

    final isAllZero = maxAbs == 0;
    if (isAllZero) {
      _consecutiveZeroFrames++;
      _hangoverRemaining = 0;
    } else {
      _consecutiveZeroFrames = 0;
    }

    final rms = sqrt(sumSquares / sampleCount);
    final threshold = max(minAbsoluteRms, _noiseFloor * speechMarginFactor);
    final activeNow = rms >= threshold;

    var hasSpeech = activeNow;
    if (activeNow) {
      _hangoverRemaining = hangoverFrames;
    } else if (!isAllZero && _hangoverRemaining > 0) {
      _hangoverRemaining--;
      hasSpeech = true;
    }

    if (!activeNow && !isAllZero) {
      // Smoothly adapt noise floor during quiet non-speech intervals.
      _noiseFloor = (_noiseFloor * 0.90) + (rms * 0.10);
      if (_noiseFloor < 12.0) _noiseFloor = 12.0;
      if (_noiseFloor > maxNoiseFloor) _noiseFloor = maxNoiseFloor;
    }

    return VadDecision(
      hasSpeech: hasSpeech,
      rmsEnergy: rms,
      noiseFloor: _noiseFloor,
      isAllZeroSilence: isAllZero,
    );
  }
}
