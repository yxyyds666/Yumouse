import Foundation

public struct ImportResult: Equatable, Sendable {
    public var cursorSet: CursorSet?
    public var capeDocument: CapeDocument?
    public var xmsDocument: XMSDocument?
    public var warnings: [ImportWarning]
    public var errors: [ImportError]

    public var succeeded: Bool {
        cursorSet != nil && errors.isEmpty
    }

    public init(cursorSet: CursorSet?, capeDocument: CapeDocument? = nil, xmsDocument: XMSDocument? = nil, warnings: [ImportWarning] = [], errors: [ImportError] = []) {
        self.cursorSet = cursorSet
        self.capeDocument = capeDocument
        self.xmsDocument = xmsDocument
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

extension ImportError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .fileNotFound(let path):
            "文件未找到：\(path)"
        case .unsupportedFileType(let ext):
            "不支持的文件类型：\(ext)"
        case .invalidCape(let reason):
            "无效的 Cape 文件：\(reason)"
        case .invalidWindowsCursor(let reason):
            "无效的 Windows 鼠标文件：\(reason)"
        }
    }
}
