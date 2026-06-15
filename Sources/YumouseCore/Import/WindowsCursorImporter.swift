import Foundation

public struct WindowsCursorImporter: Sendable {
    public init() {}

    public func importCursorTheme(at url: URL) -> ImportResult {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return ImportResult(cursorSet: nil, errors: [.fileNotFound(url.path)])
        }

        let extensionName = url.pathExtension.lowercased()
        if ["cur", "ani"].contains(extensionName) {
            let cursorSet = CursorSet(
                name: url.deletingPathExtension().lastPathComponent,
                source: .singleCursor(originalPath: url.path),
                cursors: [:]
            )
            return ImportResult(cursorSet: cursorSet, warnings: [.skippedRole("windows-cursor-decoding-not-implemented")])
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
