import Foundation

public struct CapeDocument: Equatable, Sendable {
    public var name: String
    public var author: String?
    public var version: Double
    public var cursors: [String: CapeCursor]

    public init(name: String, author: String? = nil, version: Double = 2.0, cursors: [String: CapeCursor]) {
        self.name = name
        self.author = author
        self.version = version
        self.cursors = cursors
    }

    public init(propertyListData data: Data) throws {
        guard let plist = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else {
            throw ImportError.invalidCape("Unable to read cape plist")
        }
        let name = plist["CapeName"] as? String ?? "Untitled Cape"
        let author = plist["Author"] as? String
        let version = (plist["Version"] as? NSNumber)?.doubleValue ?? 2.0
        let rawCursors = plist["Cursors"] as? [String: Any] ?? [:]
        var cursors: [String: CapeCursor] = [:]
        for (identifier, value) in rawCursors {
            guard let cursor = value as? [String: Any] else { continue }
            cursors[identifier] = try CapeCursor(dictionary: cursor)
        }
        self.init(name: name, author: author, version: version, cursors: cursors)
    }

    public func propertyListData() throws -> Data {
        try PropertyListSerialization.data(fromPropertyList: propertyList(), format: .xml, options: 0)
    }

    public func propertyList() -> [String: Any] {
        var result: [String: Any] = [
            "CapeName": name,
            "Version": version,
            "Cursors": cursors.mapValues { $0.dictionary() }
        ]
        if let author {
            result["Author"] = author
        }
        return result
    }
}

public struct CapeCursor: Equatable, Sendable {
    public var frameCount: Int
    public var frameDuration: TimeInterval
    public var hotSpotX: Double
    public var hotSpotY: Double
    public var pointsWide: Double
    public var pointsHigh: Double
    public var representations: [Data]

    public init(frameCount: Int, frameDuration: TimeInterval, hotSpotX: Double, hotSpotY: Double, pointsWide: Double, pointsHigh: Double, representations: [Data]) {
        self.frameCount = frameCount
        self.frameDuration = frameDuration
        self.hotSpotX = hotSpotX
        self.hotSpotY = hotSpotY
        self.pointsWide = pointsWide
        self.pointsHigh = pointsHigh
        self.representations = representations
    }

    public init(dictionary: [String: Any]) throws {
        guard let frameCount = (dictionary["FrameCount"] as? NSNumber)?.intValue,
              let frameDuration = (dictionary["FrameDuration"] as? NSNumber)?.doubleValue,
              let hotSpotX = (dictionary["HotSpotX"] as? NSNumber)?.doubleValue,
              let hotSpotY = (dictionary["HotSpotY"] as? NSNumber)?.doubleValue,
              let pointsWide = (dictionary["PointsWide"] as? NSNumber)?.doubleValue,
              let pointsHigh = (dictionary["PointsHigh"] as? NSNumber)?.doubleValue,
              let representations = dictionary["Representations"] as? [Data] else {
            throw ImportError.invalidCape("Cape cursor is missing required frame fields")
        }
        self.init(frameCount: frameCount, frameDuration: frameDuration, hotSpotX: hotSpotX, hotSpotY: hotSpotY, pointsWide: pointsWide, pointsHigh: pointsHigh, representations: representations)
    }

    public func dictionary() -> [String: Any] {
        [
            "FrameCount": frameCount,
            "FrameDuration": frameDuration,
            "HotSpotX": hotSpotX,
            "HotSpotY": hotSpotY,
            "PointsWide": pointsWide,
            "PointsHigh": pointsHigh,
            "Representations": representations
        ]
    }
}
