import Foundation

/// Yumouse's authoritative cursor theme model.
///
/// `.xms` is a superset of Mousecape `.cape`: identifier-keyed cursors,
/// per-frame durations, and multiple scale variants per frame. It is stored
/// as a folder bundle (`manifest.json` + `cursors/<id>/<scale>/<frame>.png`)
/// so frame images stay as plain inspectable PNG files.
public struct XMSDocument: Equatable, Sendable {
    public var name: String
    public var author: String?
    public var capeVersion: Double
    public var cursors: [String: XMSCursor]

    public init(name: String, author: String? = nil, capeVersion: Double = 2.0, cursors: [String: XMSCursor]) {
        self.name = name
        self.author = author
        self.capeVersion = capeVersion
        self.cursors = cursors
    }
}

public struct XMSCursor: Equatable, Sendable {
    public var hotSpot: CodablePoint
    public var displaySize: CodableSize
    public var frames: [XMSFrame]

    public init(hotSpot: CodablePoint, displaySize: CodableSize, frames: [XMSFrame]) {
        self.hotSpot = hotSpot
        self.displaySize = displaySize
        self.frames = frames
    }
}

public struct XMSFrame: Equatable, Sendable {
    public var duration: TimeInterval
    /// Scale label ("1x"/"2x"/"3x") to raw image bytes (PNG).
    public var scales: [String: Data]

    public init(duration: TimeInterval, scales: [String: Data]) {
        self.duration = duration
        self.scales = scales
    }
}

public enum XMSError: Error, Equatable, LocalizedError, Sendable {
    case invalidBundle(String)

    public var errorDescription: String? {
        switch self {
        case .invalidBundle(let reason):
            "无效的 .xms 包：\(reason)"
        }
    }
}
