import Foundation

public struct CapeImporter: Sendable {
    public init() {}

    public func importCape(at url: URL) -> ImportResult {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return ImportResult(cursorSet: nil, errors: [.fileNotFound(url.path)])
        }

        guard url.pathExtension.lowercased() == "cape" else {
            return ImportResult(cursorSet: nil, errors: [.unsupportedFileType(url.pathExtension)])
        }

        guard let dictionary = NSDictionary(contentsOf: url) as? [String: Any] else {
            return ImportResult(cursorSet: nil, errors: [.invalidCape("Unable to read cape plist")])
        }

        let name = dictionary["CapeName"] as? String ?? url.deletingPathExtension().lastPathComponent
        let author = dictionary["Author"] as? String
        let cursorSet = CursorSet(name: name, author: author, source: .cape(originalPath: url.path), cursors: [:])
        return ImportResult(cursorSet: cursorSet, warnings: [.skippedRole("cape-frame-decoding-not-implemented")])
    }
}
