import Foundation

public struct WindowsCursorImporter: Sendable {
    public init() {}

    public func importCursorTheme(at url: URL, assetRootDirectory: URL? = nil) -> ImportResult {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return ImportResult(cursorSet: nil, errors: [.fileNotFound(url.path)])
        }

        let extensionName = url.pathExtension.lowercased()
        if extensionName == "cur" {
            do {
                let frames = try CurParser.frames(from: Data(contentsOf: url))
                let id = UUID()
                let assetBase = assetRootDirectory?.appendingPathComponent(id.uuidString, isDirectory: true)
                let frameDirectory = assetBase?.appendingPathComponent("frames", isDirectory: true)
                if let frameDirectory {
                    try FileManager.default.createDirectory(at: frameDirectory, withIntermediateDirectories: true)
                }

                let cursorFrames = try frames.enumerated().map { index, frame in
                    let relativePath = "frames/arrow-\(index).png"
                    if let assetBase {
                        let destination = assetBase.appendingPathComponent(relativePath)
                        try frame.pngData.write(to: destination, options: .atomic)
                    }
                    return CursorFrame(imagePath: relativePath, duration: frame.duration)
                }

                let first = frames[0]
                let cursorSet = CursorSet(
                    id: id,
                    name: url.deletingPathExtension().lastPathComponent,
                    source: .singleCursor(originalPath: url.path),
                    cursors: [
                        .arrow: CursorAsset(
                            role: .arrow,
                            hotspot: first.hotspot,
                            displaySize: first.displaySize,
                            frames: cursorFrames
                        )
                    ]
                )
                return ImportResult(cursorSet: cursorSet)
            } catch {
                return ImportResult(cursorSet: nil, errors: [.invalidWindowsCursor(error.localizedDescription)])
            }
        }

        if extensionName == "ani" {
            let cursorSet = CursorSet(name: url.deletingPathExtension().lastPathComponent, source: .singleCursor(originalPath: url.path), cursors: [:])
            return ImportResult(cursorSet: cursorSet, warnings: [.skippedRole("ani-decoding-not-implemented")])
        }

        var isDirectory: ObjCBool = false
        if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory), isDirectory.boolValue {
            let cursorSet = CursorSet(
                name: url.lastPathComponent,
                source: .windowsTheme(originalPath: url.path),
                cursors: [:]
            )
            return ImportResult(cursorSet: cursorSet, warnings: [.skippedRole("inf-theme-decoding-not-implemented")])
        }

        return ImportResult(cursorSet: nil, errors: [.unsupportedFileType(extensionName)])
    }
}
