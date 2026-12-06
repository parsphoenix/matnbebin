import AVFoundation
import CoreMedia
import ReplayKit

/// ReplayKit Broadcast Upload Extension capturing system app playback audio
/// under the strict ~50 MB extension memory budget and streaming 16 kHz PCM16
/// mono frames via the App Group ring buffer.
final class SampleHandler: RPBroadcastSampleHandler {
    private let ringBuffer = AppGroupAudioRingBuffer()

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        ringBuffer.reset()
    }

    override func broadcastPaused() {
        // Handled cleanly by container app silence / pause state.
    }

    override func broadcastResumed() {
        // Container app automatically resumes reading incoming buffers.
    }

    override func broadcastFinished() {
        ringBuffer.reset()
    }

    override func processSampleBuffer(
        _ sampleBuffer: CMSampleBuffer,
        with sampleBufferType: RPSampleBufferType
    ) {
        // Ignore video frames and mic frames when capturing system app audio.
        guard sampleBufferType == .audioApp else { return }
        guard let pcm16 = convertTo16kMonoPcm16(sampleBuffer: sampleBuffer),
              !pcm16.isEmpty else {
            return
        }
        ringBuffer.writePcm(pcm16)
    }

    /// Lightweight linear downsampler converting ReplayKit audio buffers (often 44.1/48kHz
    /// float32 or int16 stereo) to 16 kHz mono Int16 PCM with minimal memory overhead.
    private func convertTo16kMonoPcm16(sampleBuffer: CMSampleBuffer) -> Data? {
        guard let formatDesc = CMSampleBufferGetFormatDescription(sampleBuffer),
              let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(formatDesc)?.pointee else {
            return nil
        }

        var blockBuffer: CMBlockBuffer?
        var audioBufferList = AudioBufferList(
            mNumberBuffers: 1,
            mBuffers: AudioBuffer(mNumberChannels: 1, mDataByteSize: 0, mData: nil)
        )
        let status = CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(
            sampleBuffer,
            bufferListSizeNeededOut: nil,
            bufferListOut: &audioBufferList,
            bufferListSize: MemoryLayout<AudioBufferList>.size,
            blockBufferAllocator: nil,
            blockBufferMemoryAllocator: nil,
            flags: kCMSampleBufferFlag_AudioBufferList_Assure16ByteAlignment,
            audioBufferListOut: &audioBufferList,
            blockBufferOut: &blockBuffer
        )
        guard status == noErr,
              let rawPtr = audioBufferList.mBuffers.mData else {
            return nil
        }

        let byteCount = Int(audioBufferList.mBuffers.mDataByteSize)
        let channels = max(Int(asbd.mChannelsPerFrame), 1)
        let sourceRate = asbd.mSampleRate > 0 ? asbd.mSampleRate : 48000.0
        let isFloat = (asbd.mFormatFlags & kAudioFormatFlagIsFloat) != 0
        let bytesPerSample = isFloat ? 4 : 2
        let frameCount = byteCount / (bytesPerSample * channels)
        guard frameCount > 0 else { return nil }

        let step = max(sourceRate / 16000.0, 1.0)
        let outFrames = max(Int(Double(frameCount) / step), 1)
        var outData = Data(capacity: outFrames * 2)

        if isFloat {
            let floats = rawPtr.bindMemory(to: Float32.self, capacity: frameCount * channels)
            var idx = 0.0
            while Int(idx) < frameCount {
                let base = Int(idx) * channels
                var sum: Float = 0
                for c in 0..<channels {
                    sum += floats[base + c]
                }
                let mono = max(-1.0, min(1.0, sum / Float(channels)))
                var sample = Int16(mono * 32767.0)
                withUnsafeBytes(of: &sample) { outData.append(contentsOf: $0) }
                idx += step
            }
        } else {
            let ints = rawPtr.bindMemory(to: Int16.self, capacity: frameCount * channels)
            var idx = 0.0
            while Int(idx) < frameCount {
                let base = Int(idx) * channels
                var sum: Int32 = 0
                for c in 0..<channels {
                    sum += Int32(ints[base + c])
                }
                var sample = Int16(clamping: sum / Int32(channels))
                withUnsafeBytes(of: &sample) { outData.append(contentsOf: $0) }
                idx += step
            }
        }
        return outData
    }
}
