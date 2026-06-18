import AppKit
import Foundation

/// Lossless-as-possible conversion between Yumouse's `XMSDocument` and
/// Mousecape `CapeDocument`.
///
/// - cape → xms: each `Representation` is one scale variant whose frames are
///   stacked vertically (`FrameCount`); we infer the scale from
///   imageWidth / PointsWide and slice into per-frame PNGs.
/// - xms → cape: each scale's frames are stacked back into one vertical image
///   (one `Representation`). Per-frame durations degrade to a single
///   `FrameDuration` (the first frame's), matching cape's data model.
public enum XMSCapeBridge {
    public static func xmsDocument(from cape: CapeDocument) throws -> XMSDocument {
        var cursors: [String: XMSCursor] = [:]
        for (identifier, capeCursor) in cape.cursors {
            cursors[identifier] = try xmsCursor(from: capeCursor)
        }
        return XMSDocument(name: cape.name, author: cape.author, capeVersion: cape.version, cursors: cursors)
    }

    public static func capeDocument(from xms: XMSDocument) throws -> CapeDocument {
        var cursors: [String: CapeCursor] = [:]
        for (identifier, xmsCursor) in xms.cursors {
            cursors[identifier] = try capeCursor(from: xmsCursor)
        }
        return CapeDocument(name: xms.name, author: xms.author, version: xms.capeVersion, cursors: cursors)
    }

    // MARK: - cape -> xms

    private static func xmsCursor(from cape: CapeCursor) throws -> XMSCursor {
        let frameCount = max(cape.frameCount, 1)
        // frameIndex -> (scaleLabel -> png)
        var perFrameScales: [[String: Data]] = Array(repeating: [:], count: frameCount)

        for repData in cape.representations {
            guard let image = decode(repData) else {
                throw XMSError.invalidBundle("unable to decode cape representation")
            }
            let scaleLabel = scaleLabel(imageWidth: image.width, pointsWide: cape.pointsWide)
            let frames = try sliceVertically(image, into: frameCount)
            for (index, frame) in frames.enumerated() {
                perFrameScales[index][scaleLabel] = frame
            }
        }

        let frames = perFrameScales.map { XMSFrame(duration: cape.frameDuration, scales: $0) }
        return XMSCursor(
            hotSpot: CodablePoint(x: cape.hotSpotX, y: cape.hotSpotY),
            displaySize: CodableSize(width: cape.pointsWide, height: cape.pointsHigh),
            frames: frames
        )
    }

    // MARK: - xms -> cape

    private static func capeCursor(from xms: XMSCursor) throws -> CapeCursor {
        let frameCount = max(xms.frames.count, 1)
        let duration = xms.frames.first?.duration ?? 1.0

        // Collect the scale labels present across all frames; stack each scale.
        let scaleLabels = Set(xms.frames.flatMap { $0.scales.keys })
        // cape orders representations smallest-first (1x, 2x, ...).
        let orderedScales = scaleLabels.sorted { scaleRank($0) < scaleRank($1) }

        var representations: [Data] = []
        for scale in orderedScales {
            let frameImages = try xms.frames.compactMap { frame -> CGImage? in
                guard let png = frame.scales[scale] else { return nil }
                return decode(png)
            }
            guard frameImages.count == xms.frames.count, let stacked = stackVertically(frameImages) else {
                continue
            }
            representations.append(stacked)
        }
        guard !representations.isEmpty else {
            throw XMSError.invalidBundle("cursor has no usable representations")
        }

        return CapeCursor(
            frameCount: frameCount, frameDuration: duration,
            hotSpotX: xms.hotSpot.x, hotSpotY: xms.hotSpot.y,
            pointsWide: xms.displaySize.width, pointsHigh: xms.displaySize.height,
            representations: representations
        )
    }

    // MARK: - Scale helpers

    private static func scaleLabel(imageWidth: Int, pointsWide: Double) -> String {
        guard pointsWide > 0 else { return "1x" }
        let factor = Int((Double(imageWidth) / pointsWide).rounded())
        return "\(max(factor, 1))x"
    }

    private static func scaleRank(_ label: String) -> Int {
        Int(label.dropLast()) ?? Int.max
    }

    // MARK: - Image slicing / stacking

    private static func decode(_ data: Data) -> CGImage? {
        NSBitmapImageRep(data: data)?.cgImage
    }

    private static func encode(_ image: CGImage) -> Data? {
        NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
    }

    private static func sliceVertically(_ image: CGImage, into count: Int) throws -> [Data] {
        guard count > 1 else {
            guard let png = encode(image) else {
                throw XMSError.invalidBundle("unable to encode cape frame")
            }
            return [png]
        }
        let frameHeight = image.height / count
        guard frameHeight > 0 else {
            throw XMSError.invalidBundle("cape frame count exceeds image height")
        }
        return try (0..<count).map { index in
            let rect = CGRect(x: 0, y: index * frameHeight, width: image.width, height: frameHeight)
            guard let cropped = image.cropping(to: rect), let png = encode(cropped) else {
                throw XMSError.invalidBundle("unable to slice cape frame")
            }
            return png
        }
    }

    private static func stackVertically(_ images: [CGImage]) -> Data? {
        guard let first = images.first else { return nil }
        let width = first.width
        let frameHeight = first.height
        let totalHeight = frameHeight * images.count
        guard let context = CGContext(
            data: nil, width: width, height: totalHeight,
            bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }

        for (index, image) in images.enumerated() {
            // CGContext origin is bottom-left; frame 0 must be at the top.
            let y = (images.count - 1 - index) * frameHeight
            context.draw(image, in: CGRect(x: 0, y: y, width: width, height: frameHeight))
        }
        guard let stacked = context.makeImage() else { return nil }
        return encode(stacked)
    }
}
