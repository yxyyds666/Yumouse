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
        if var cursorSet = result.cursorSet, result.errors.isEmpty {
            if result.capeDocument != nil {
                cursorSet.capePath = "cape.plist"
            }
            try store.save(cursorSet, capeDocument: result.capeDocument)
        }
        return result
    }

    @discardableResult
    public func importWindowsCursorTheme(at url: URL) throws -> ImportResult {
        let result = WindowsCursorImporter().importCursorTheme(at: url, assetRootDirectory: store.cursorSetsDirectory)
        if var cursorSet = result.cursorSet, result.errors.isEmpty {
            if result.capeDocument != nil {
                cursorSet.capePath = "cape.plist"
            }
            try store.save(cursorSet, capeDocument: result.capeDocument)
        }
        return result
    }

    public func apply(_ cursorSet: CursorSet) async throws {
        if let capeURL = store.capeURL(for: cursorSet) {
            try await helperClient.applyCape(at: capeURL)
        } else {
            let payload = try HelperPayload(cursorSet: cursorSet, assetDirectory: store.assetDirectory(for: cursorSet))
            try await helperClient.apply(payload)
        }
    }

    public func exportCape(_ cursorSet: CursorSet, to destination: URL) throws {
        guard let capeURL = store.capeURL(for: cursorSet) else {
            throw ImportError.invalidCape("Cursor set does not include a canonical cape file")
        }
        try FileManager.default.copyItem(at: capeURL, to: destination)
    }

    public func restoreDefaults() async throws {
        try await helperClient.restoreDefaults()
    }
}
