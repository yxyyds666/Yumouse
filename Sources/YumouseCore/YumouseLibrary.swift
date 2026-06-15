import Foundation

public struct YumouseLibrary: Sendable {
    public static let preview = YumouseLibrary(store: CursorSetStore(), helperClient: MockHelperClient())

    public static func live(helperURL: URL) -> YumouseLibrary {
        YumouseLibrary(store: CursorSetStore(), helperClient: ProcessHelperClient(executableURL: helperURL))
    }

    private let store: CursorSetStore
    private let helperClient: any HelperClient

    public init(store: CursorSetStore = CursorSetStore(), helperClient: any HelperClient) {
        self.store = store
        self.helperClient = helperClient
    }

    public func listCursorSets() throws -> [CursorSet] {
        try store.list()
    }

    public func save(_ cursorSet: CursorSet) throws {
        try store.save(cursorSet)
    }

    public func delete(_ cursorSet: CursorSet) throws {
        try store.delete(id: cursorSet.id)
    }

    public func frameURL(for cursorSet: CursorSet, frame: CursorFrame) -> URL {
        store.assetDirectory(for: cursorSet).appendingPathComponent(frame.imagePath)
    }

    @discardableResult
    public func importCape(at url: URL) throws -> ImportResult {
        let result = CapeImporter().importCape(at: url, assetRootDirectory: store.cursorSetsDirectory)
        if let cursorSet = result.cursorSet, result.errors.isEmpty {
            try store.save(cursorSet)
        }
        return result
    }

    @discardableResult
    public func importWindowsCursorTheme(at url: URL) throws -> ImportResult {
        let result = WindowsCursorImporter().importCursorTheme(at: url, assetRootDirectory: store.cursorSetsDirectory)
        if let cursorSet = result.cursorSet, result.errors.isEmpty {
            try store.save(cursorSet)
        }
        return result
    }

    public func apply(_ cursorSet: CursorSet) async throws {
        let payload = try HelperPayload(cursorSet: cursorSet, assetDirectory: store.assetDirectory(for: cursorSet))
        try await helperClient.apply(payload)
    }

    public func restoreDefaults() async throws {
        try await helperClient.restoreDefaults()
    }
}
