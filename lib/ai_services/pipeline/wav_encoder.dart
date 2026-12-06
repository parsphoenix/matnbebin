import 'dart:typed_data';

/// Encodes raw PCM16 little-endian mono frames into an in-memory RIFF WAV buffer,
/// with optional 16 kHz -> 8 kHz downsampling for weak/high-ping networks.
class WavEncoder {
  WavEncoder._();

  /// Applies automatic digital speech gain so low-volume playback (e.g. volume
  /// level 1-15%) still reaches crisp recognition amplitude without clipping.
  static Uint8List normalizePcm16Agc(
    Uint8List pcm16Mono, {
    int minPeakToBoost = 6,
    int targetPeak = 18000,
    double maxGain = 32.0,
  }) {
    final sampleCount = pcm16Mono.length ~/ 2;
    if (sampleCount <= 0) return pcm16Mono;

    final inView = ByteData.sublistView(pcm16Mono);
    var maxAbs = 0;
    for (var i = 0; i < sampleCount; i++) {
      final sample = inView.getInt16(i * 2, Endian.little);
      final absVal = sample < 0 ? -sample : sample;
      if (absVal > maxAbs) maxAbs = absVal;
    }

    if (maxAbs < minPeakToBoost || maxAbs >= targetPeak) {
      return pcm16Mono;
    }

    final gain = (targetPeak / maxAbs).clamp(1.0, maxGain);
    if (gain <= 1.15) return pcm16Mono;

    final out = Uint8List(sampleCount * 2);
    final outView = ByteData.sublistView(out);
    for (var i = 0; i < sampleCount; i++) {
      final sample = inView.getInt16(i * 2, Endian.little);
      final boosted = (sample * gain).round().clamp(-32768, 32767);
      outView.setInt16(i * 2, boosted, Endian.little);
    }
    return out;
  }

  /// Downsamples 16 kHz PCM16 mono to 8 kHz PCM16 mono (halves upload size).
  static Uint8List downsample16kTo8k(Uint8List pcm16kMono) {
    final sampleCount = pcm16kMono.length ~/ 2;
    final outSamples = sampleCount ~/ 2;
    if (outSamples <= 0) return Uint8List(0);

    final inView = ByteData.sublistView(pcm16kMono);
    final out = Uint8List(outSamples * 2);
    final outView = ByteData.sublistView(out);

    for (var i = 0; i < outSamples; i++) {
      final s1 = inView.getInt16((i * 2) * 2, Endian.little);
      final s2 = inView.getInt16((i * 2 + 1) * 2, Endian.little);
      final avg = (s1 + s2) >> 1;
      outView.setInt16(i * 2, avg, Endian.little);
    }
    return out;
  }

  /// Wraps [pcm16Mono] with a standard 44-byte WAV header (zero disk I/O).
  static Uint8List encodePcm16Mono(
    Uint8List pcm16Mono, {
    int sampleRateHz = 16000,
    int channels = 1,
  }) {
    const bitsPerSample = 16;
    final byteRate = sampleRateHz * channels * (bitsPerSample ~/ 8);
    final blockAlign = channels * (bitsPerSample ~/ 8);
    final dataSize = pcm16Mono.length;
    final fileSizeMinus8 = 36 + dataSize;

    final out = Uint8List(44 + dataSize);
    final header = ByteData.sublistView(out, 0, 44);

    // RIFF header
    out.setRange(0, 4, [0x52, 0x49, 0x46, 0x46]); // "RIFF"
    header.setUint32(4, fileSizeMinus8, Endian.little);
    out.setRange(8, 12, [0x57, 0x41, 0x56, 0x45]); // "WAVE"

    // fmt subchunk
    out.setRange(12, 16, [0x66, 0x6D, 0x74, 0x20]); // "fmt "
    header.setUint32(16, 16, Endian.little); // PCM subchunk size
    header.setUint16(20, 1, Endian.little); // PCM format = 1
    header.setUint16(22, channels, Endian.little);
    header.setUint32(24, sampleRateHz, Endian.little);
    header.setUint32(28, byteRate, Endian.little);
    header.setUint16(32, blockAlign, Endian.little);
    header.setUint16(34, bitsPerSample, Endian.little);

    // data subchunk
    out.setRange(36, 40, [0x64, 0x61, 0x74, 0x61]); // "data"
    header.setUint32(40, dataSize, Endian.little);
    out.setRange(44, 44 + dataSize, pcm16Mono);

    return out;
  }

  /// Computes audio duration in seconds from PCM16 mono byte length.
  static double durationSeconds(
    int pcmByteLength, {
    int sampleRateHz = 16000,
    int channels = 1,
  }) {
    if (pcmByteLength <= 0 || sampleRateHz <= 0 || channels <= 0) return 0;
    return pcmByteLength / (sampleRateHz * channels * 2);
  }
}
