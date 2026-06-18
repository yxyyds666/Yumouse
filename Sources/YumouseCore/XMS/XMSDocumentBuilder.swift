import AppKit
import Foundation

/// Builds an `XMSDocument` directly from parsed Windows cursor frames,
/// preserving per-frame durations (unlike cape's single FrameDuration).
///
/// Mirrors `CapeDocumentBuilder`'s explicit role->identifier mapping and
/// priority dedup so aliases (e.g. UpArrow) cannot overwrite a primary role
/// (e.g. Arrow). No substring/fuzzy matching.
public enum XMSDocumentBuilder {
    public static func document(name: String, author: String? = "Yumouse", entries: [(windowsRole: String, frames: [ParsedCursorFrame])]) -> XMSDocument {
        var selectedRoles: [String: String] = [:]
        var cursors: [String: XMSCursor] = [:]

        for entry in entries {
            guard let identifier = CapeCursorIdentifierMapper.identifier(forWindowsRole: entry.windowsRole),
                  let first = entry.frames.first else {
                continue
            }
            if let existing = selectedRoles[identifier],
               CapeCursorIdentifierMapper.priority(forWindowsRole: entry.windowsRole) >= CapeCursorIdentifierMapper.priority(forWindowsRole: existing) {
                continue
            }

            let metrics = normalizedMetrics(for: first)
            let scaleLabel = scaleLabel(pixelWidth: first.displaySize.width, pointWidth: metrics.size.width)
            let frames = entry.frames.map { frame in
                XMSFrame(duration: frame.duration, scales: [scaleLabel: frame.pngData])
            }
            cursors[identifier] = XMSCursor(hotSpot: metrics.hotspot, displaySize: metrics.size, frames: frames)
            selectedRoles[identifier] = entry.windowsRole
        }

        return XMSDocument(name: name, author: author, cursors: cursors)
    }

    /// macOS cursors are sized in points (~32). Windows assets are often
    /// supplied at 48/64px; normalize the nominal size and hotspot to points.
    private static func normalizedMetrics(for frame: ParsedCursorFrame) -> (size: CodableSize, hotspot: CodablePoint) {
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

    private static func scaleLabel(pixelWidth: Double, pointWidth: Double) -> String {
        guard pointWidth > 0 else { return "1x" }
        let factor = Int((pixelWidth / pointWidth).rounded())
        return "\(max(factor, 1))x"
    }
}
