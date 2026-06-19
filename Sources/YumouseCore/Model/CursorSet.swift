import Foundation

public struct CursorSet: Codable, Identifiable, Equatable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var author: String?
    public var source: CursorSetSource
    public var cursors: [SystemCursorRole: CursorAsset]
    public var capePath: String?
    public var xmsPath: String?

    public init(
        id: UUID = UUID(),
        name: String,
        author: String? = nil,
        source: CursorSetSource,
        cursors: [SystemCursorRole: CursorAsset],
        capePath: String? = nil,
        xmsPath: String? = nil
    ) {
        self.id = id
        self.name = name
        self.author = author
        self.source = source
        self.cursors = cursors
        self.capePath = capePath
        self.xmsPath = xmsPath
    }
}

public enum CursorSetSource: Codable, Equatable, Hashable, Sendable {
    case cape(originalPath: String)
    case windowsTheme(originalPath: String)
    case singleCursor(originalPath: String)
    case yumouse
}

public enum SystemCursorRole: String, Codable, CaseIterable, Hashable, Sendable {
    case arrow
    case iBeam = "ibeam"
    case pointingHand
    case crosshair
    case closedHand
    case openHand
    case resizeLeftRight
    case resizeUpDown
    case busy
}

public struct CursorAsset: Codable, Equatable, Hashable, Sendable {
    public var role: SystemCursorRole
    public var hotspot: CodablePoint
    public var displaySize: CodableSize
    public var frames: [CursorFrame]

    public init(role: SystemCursorRole, hotspot: CodablePoint, displaySize: CodableSize, frames: [CursorFrame]) {
        self.role = role
        self.hotspot = hotspot
        self.displaySize = displaySize
        self.frames = frames
    }
}

public struct CursorFrame: Codable, Equatable, Hashable, Sendable {
    public var imagePath: String
    public var duration: TimeInterval

    public init(imagePath: String, duration: TimeInterval) {
        self.imagePath = imagePath
        self.duration = duration
    }
}

public struct CodablePoint: Codable, Equatable, Hashable, Sendable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

public struct CodableSize: Codable, Equatable, Hashable, Sendable {
    public var width: Double
    public var height: Double

    public init(width: Double, height: Double) {
        self.width = width
        self.height = height
    }
}

public extension JSONEncoder {
    static var yumouse: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}

public extension JSONDecoder {
    static var yumouse: JSONDecoder {
        JSONDecoder()
    }
}
