import AppKit
import Foundation

public enum CapeDocumentBuilder {
    public static func document(name: String, author: String? = "Yumouse", entries: [(windowsRole: String, frames: [ParsedCursorFrame])]) -> CapeDocument {
        var selectedRoles: [String: String] = [:]
        var cursors: [String: CapeCursor] = [:]

        for entry in entries {
            guard let identifier = CapeCursorIdentifierMapper.identifier(forWindowsRole: entry.windowsRole),
                  let first = entry.frames.first else {
                continue
            }
            if let existingWindowsRole = selectedRoles[identifier],
               CapeCursorIdentifierMapper.priority(forWindowsRole: entry.windowsRole) >= CapeCursorIdentifierMapper.priority(forWindowsRole: existingWindowsRole) {
                continue
            }
            let metrics = normalizedMacCursorMetrics(for: first)
            cursors[identifier] = CapeCursor(
                frameCount: entry.frames.count,
                frameDuration: first.duration,
                hotSpotX: metrics.hotspot.x,
                hotSpotY: metrics.hotspot.y,
                pointsWide: metrics.size.width,
                pointsHigh: metrics.size.height,
                representations: packedRepresentations(from: entry.frames)
            )
            selectedRoles[identifier] = entry.windowsRole
        }

        return CapeDocument(name: name, author: author, cursors: cursors)
    }

    private static func normalizedMacCursorMetrics(for frame: ParsedCursorFrame) -> (size: CodableSize, hotspot: CodablePoint) {
        let maxDimension = max(frame.displaySize.width, frame.displaySize.height)
        guard maxDimension > 64 else {
            return (frame.displaySize, frame.hotspot)
        }

        let scale = maxDimension / 32
        return (
            CodableSize(width: frame.displaySize.width / scale, height: frame.displaySize.height / scale),
            CodablePoint(x: frame.hotspot.x / scale, y: frame.hotspot.y / scale)
        )
    }

    private static func packedRepresentations(from frames: [ParsedCursorFrame]) -> [Data] {
        guard frames.count > 1,
              let firstRep = NSBitmapImageRep(data: frames[0].pngData) else {
            return frames.map { $0.pngData }
        }

        let frameWidth = firstRep.pixelsWide
        let frameHeight = firstRep.pixelsHigh
        guard let strip = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: frameWidth,
            pixelsHigh: frameHeight * frames.count,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bitmapFormat: .alphaFirst,
            bytesPerRow: frameWidth * 4,
            bitsPerPixel: 32
        ), let context = NSGraphicsContext(bitmapImageRep: strip) else {
            return frames.map { $0.pngData }
        }

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        context.cgContext.clear(CGRect(x: 0, y: 0, width: frameWidth, height: frameHeight * frames.count))
        for (index, frame) in frames.enumerated() {
            guard let image = NSImage(data: frame.pngData) else { continue }
            image.draw(in: NSRect(x: 0, y: frameHeight * (frames.count - index - 1), width: frameWidth, height: frameHeight))
        }
        NSGraphicsContext.restoreGraphicsState()

        return strip.representation(using: .tiff, properties: [.compressionMethod: NSNumber(value: NSBitmapImageRep.TIFFCompression.lzw.rawValue)]).map { [$0] } ?? frames.map { $0.pngData }
    }
}
