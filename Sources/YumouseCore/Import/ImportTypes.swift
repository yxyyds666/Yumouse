import Foundation

public struct ImportResult: Equatable, Sendable {
    public var cursorSet: CursorSet?
    public var warnings: [ImportWarning]
    public var errors: [ImportError]

    public var succeeded: Bool {
        cursorSet != nil && errors.isEmpty
    }

    public init(cursorSet: CursorSet?, warnings: [ImportWarning] = [], errors: [ImportError] = []) {
        self.cursorSet = cursorSet
        self.warnings = warnings
        self.errors = errors
    }
}

public enum ImportWarning: Equatable, Sendable {
    case skippedRole(String)
    case guessedNominalSize(path: String, width: Int, height: Int)
    case truncatedFrames(path: String, maxFrames: Int)
}

public enum ImportError: Error, Equatable, Sendable {
    case fileNotFound(String)
    case unsupportedFileType(String)
    case invalidCape(String)
    case invalidWindowsCursor(String)
}
