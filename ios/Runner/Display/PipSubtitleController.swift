import AVFoundation
import AVKit
import CoreMedia
import CoreVideo
import UIKit

/// Renders live subtitle text frames into an iOS Picture-in-Picture window
/// (`AVPictureInPictureController` + `AVSampleBufferDisplayLayer`), honoring iOS's
/// prohibition on arbitrary third-party app overlays.
final class PipSubtitleController: NSObject, AVPictureInPictureControllerDelegate, AVPictureInPictureSampleBufferPlaybackDelegate {
    private var pipController: AVPictureInPictureController?
    private var displayLayer: AVSampleBufferDisplayLayer?
    private weak var hostView: UIView?
    private var currentConfig: OverlayConfigPigeon?
    private var isPlaying = true

    @MainActor
    func start(config: OverlayConfigPigeon) -> Bool {
        guard AVPictureInPictureController.isPictureInPictureSupported() else {
            return false
        }
        currentConfig = config
        setupLayerIfNeeded()

        if let layer = displayLayer {
            let source = AVPictureInPictureController.ContentSource(
                sampleBufferDisplayLayer: layer,
                playbackDelegate: self
            )
            let pip = AVPictureInPictureController(contentSource: source)
            pip.delegate = self
            pip.canStartPictureInPictureAutomaticallyFromInline = true
            pipController = pip

            renderFrame(original: "Matnbebin PiP", translated: "Ready for subtitles...", isPaused: false)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                pip.startPictureInPicture()
            }
            return true
        }
        return false
    }

    @MainActor
    func updateSubtitle(_ subtitle: OverlaySubtitlePigeon) {
        guard displayLayer != nil else { return }
        isPlaying = !subtitle.isPaused
        renderFrame(
            original: subtitle.originalText,
            translated: subtitle.translatedText,
            isPaused: subtitle.isPaused
        )
    }

    @MainActor
    func stop() {
        pipController?.stopPictureInPicture()
        pipController = nil
        displayLayer?.removeFromSuperlayer()
        displayLayer = nil
        hostView?.removeFromSuperview()
        hostView = nil
    }

    @MainActor
    private func setupLayerIfNeeded() {
        guard displayLayer == nil else { return }
        guard let window = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive })?
            .windows.first(where: { $0.isKeyWindow }),
              let rootView = window.rootViewController?.view else {
            return
        }

        let container = UIView(frame: CGRect(x: 0, y: 0, width: 320, height: 90))
        container.alpha = 0.01
        container.isUserInteractionEnabled = false
        rootView.addSubview(container)
        hostView = container

        let layer = AVSampleBufferDisplayLayer()
        layer.frame = container.bounds
        layer.videoGravity = .resizeAspect
        container.layer.addSublayer(layer)
        displayLayer = layer
    }

    @MainActor
    private func renderFrame(original: String, translated: String, isPaused: Bool) {
        guard let layer = displayLayer else { return }
        let width = 640
        let height = 180

        var pixelBuffer: CVPixelBuffer?
        let attrs: [CFString: Any] = [
            kCVPixelBufferCGImageCompatibilityKey: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey: true,
        ]
        CVPixelBufferCreate(
            kCFAllocatorDefault,
            width,
            height,
            kCVPixelFormatType_32ARGB,
            attrs as CFDictionary,
            &pixelBuffer
        )
        guard let pb = pixelBuffer else { return }

        CVPixelBufferLockBaseAddress(pb, [])
        if let ctx = CGContext(
            data: CVPixelBufferGetBaseAddress(pb),
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(pb),
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue
        ) {
            UIGraphicsPushContext(ctx)
            ctx.translateBy(x: 0, y: CGFloat(height))
            ctx.scaleBy(x: 1, y: -1)

            // Dark background
            UIColor(red: 0.06, green: 0.07, blue: 0.09, alpha: 1.0).setFill()
            UIRectFill(CGRect(x: 0, y: 0, width: width, height: height))

            // Orange top accent bar
            UIColor(red: 1.0, green: 0.43, blue: 0.0, alpha: 1.0).setFill()
            UIRectFill(CGRect(x: 0, y: 0, width: width, height: 4))

            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = (currentConfig?.isRtl ?? false) ? .right : .left
            paragraph.lineBreakMode = .byTruncatingHead

            let headerAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 16, weight: .semibold),
                .foregroundColor: UIColor(red: 1.0, green: 0.55, blue: 0.22, alpha: 1.0),
            ]
            NSString(string: isPaused ? "Matnbebin • PAUSED" : "Matnbebin • LIVE")
                .draw(in: CGRect(x: 20, y: 12, width: width - 40, height: 22), withAttributes: headerAttr)

            let origAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 20, weight: .regular),
                .foregroundColor: UIColor(white: 0.78, alpha: 1.0),
                .paragraphStyle: paragraph,
            ]
            NSString(string: original)
                .draw(in: CGRect(x: 20, y: 40, width: width - 40, height: 44), withAttributes: origAttr)

            let transAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 24, weight: .semibold),
                .foregroundColor: UIColor.white,
                .paragraphStyle: paragraph,
            ]
            NSString(string: translated)
                .draw(in: CGRect(x: 20, y: 88, width: width - 40, height: 78), withAttributes: transAttr)

            UIGraphicsPopContext()
        }
        CVPixelBufferUnlockBaseAddress(pb, [])

        var formatDesc: CMVideoFormatDescription?
        CMVideoFormatDescriptionCreateForImageBuffer(
            allocator: kCFAllocatorDefault,
            imageBuffer: pb,
            formatDescriptionOut: &formatDesc
        )
        guard let desc = formatDesc else { return }

        var timing = CMSampleTimingInfo(
            duration: CMTime(value: 1, timescale: 2),
            presentationTimeStamp: CMTime(seconds: CACurrentMediaTime(), preferredTimescale: 600),
            decodeTimeStamp: .invalid
        )
        var sampleBuffer: CMSampleBuffer?
        CMSampleBufferCreateReadyWithImageBuffer(
            allocator: kCFAllocatorDefault,
            imageBuffer: pb,
            formatDescription: desc,
            sampleTiming: &timing,
            sampleBufferOut: &sampleBuffer
        )
        if let sb = sampleBuffer {
            layer.enqueue(sb)
        }
    }

    // MARK: - AVPictureInPictureSampleBufferPlaybackDelegate
    func pictureInPictureController(_ pictureInPictureController: AVPictureInPictureController, setPlaying playing: Bool) {
        isPlaying = playing
    }

    func pictureInPictureControllerTimeRangeForPlayback(_ pictureInPictureController: AVPictureInPictureController) -> CMTimeRange {
        CMTimeRange(start: .zero, duration: .positiveInfinity)
    }

    func pictureInPictureControllerIsPlaybackPaused(_ pictureInPictureController: AVPictureInPictureController) -> Bool {
        !isPlaying
    }

    func pictureInPictureController(_ pictureInPictureController: AVPictureInPictureController, didTransitionToRenderSize newRenderSize: CMVideoDimensions) {}

    func pictureInPictureController(_ pictureInPictureController: AVPictureInPictureController, skipByInterval skipInterval: CMTime, completion completionHandler: @escaping () -> Void) {
        completionHandler()
    }
}
