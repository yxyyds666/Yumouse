import Foundation

// MARK: - Manifest (on-disk JSON shape; image bytes live as separate files)

private struct XMSManifest: Codable {
    var format: String
    var version: Int
    var name: String
    var author: String?
    var capeVersion: Double
    var cursors: [String: Cursor]

    struct Cursor: Codable {
        var hotSpotX: Double
        var hotSpotY: Double
        var pointsWide: Double
        var pointsHigh: Double
        var frames: [Frame]
    }

    struct Frame: Codable {
        var duration: Double
        /// scale label -> relative filename within cursors/<id>/<scale>/
        var scales: [String: String]
    }
}

extension XMSDocument {
    static let manifestName = "manifest.json"
    static let cursorsDirName = "cursors"

    /// Writes the document as an `.xms` folder bundle at `url`, replacing any
    /// existing bundle at that path.
    public func write(to url: URL) throws {
        let fm = FileManager.default
        if fm.fileExists(atPath: url.path) {
            try fm.removeItem(at: url)
        }
        try fm.createDirectory(at: url, withIntermediateDirectories: true)

        var manifestCursors: [String: XMSManifest.Cursor] = [:]
        for (identifier, cursor) in cursors {
            var manifestFrames: [XMSManifest.Frame] = []
            for (frameIndex, frame) in cursor.frames.enumerated() {
                var scaleFilenames: [String: String] = [:]
                for (scale, bytes) in frame.scales {
                    let dir = url
                        .appendingPathComponent(Self.cursorsDirName, isDirectory: true)
                        .appendingPathComponent(identifier, isDirectory: true)
                        .appendingPathComponent(scale, isDirectory: true)
                    try fm.createDirectory(at: dir, withIntermediateDirectories: true)
                    let filename = "\(frameIndex).png"
                    try bytes.write(to: dir.appendingPathComponent(filename), options: .atomic)
                    scaleFilenames[scale] = filename
                }
                manifestFrames.append(.init(duration: frame.duration, scales: scaleFilenames))
            }
            manifestCursors[identifier] = .init(
                hotSpotX: cursor.hotSpot.x,
                hotSpotY: cursor.hotSpot.y,
                pointsWide: cursor.displaySize.width,
                pointsHigh: cursor.displaySize.height,
                frames: manifestFrames
            )
        }

        let manifest = XMSManifest(
            format: "xms", version: 1, name: name, author: author,
            capeVersion: capeVersion, cursors: manifestCursors
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(manifest)
        try data.write(to: url.appendingPathComponent(Self.manifestName), options: .atomic)
    }

    /// Loads an `.xms` folder bundle from `url`.
    public init(contentsOf url: URL) throws {
        let manifestURL = url.appendingPathComponent(XMSDocument.manifestName)
        guard let data = try? Data(contentsOf: manifestURL) else {
            throw XMSError.invalidBundle("missing \(XMSDocument.manifestName)")
        }
        let manifest: XMSManifest
        do {
            manifest = try JSONDecoder().decode(XMSManifest.self, from: data)
        } catch {
            throw XMSError.invalidBundle("unreadable manifest: \(error.localizedDescription)")
        }

        var cursors: [String: XMSCursor] = [:]
        for (identifier, mCursor) in manifest.cursors {
            var frames: [XMSFrame] = []
            for mFrame in mCursor.frames {
                var scales: [String: Data] = [:]
                for (scale, filename) in mFrame.scales {
                    let fileURL = url
                        .appendingPathComponent(XMSDocument.cursorsDirName, isDirectory: true)
                        .appendingPathComponent(identifier, isDirectory: true)
                        .appendingPathComponent(scale, isDirectory: true)
                        .appendingPathComponent(filename)
                    guard let bytes = try? Data(contentsOf: fileURL) else {
                        throw XMSError.invalidBundle("missing frame \(identifier)/\(scale)/\(filename)")
                    }
                    scales[scale] = bytes
                }
                frames.append(XMSFrame(duration: mFrame.duration, scales: scales))
            }
            cursors[identifier] = XMSCursor(
                hotSpot: CodablePoint(x: mCursor.hotSpotX, y: mCursor.hotSpotY),
                displaySize: CodableSize(width: mCursor.pointsWide, height: mCursor.pointsHigh),
                frames: frames
            )
        }
        self.init(name: manifest.name, author: manifest.author, capeVersion: manifest.capeVersion, cursors: cursors)
    }
}
