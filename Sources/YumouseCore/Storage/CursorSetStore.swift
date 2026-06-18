import Foundation

public struct CursorSetStore: Sendable {
    public let rootDirectory: URL

    public init(rootDirectory: URL = CursorSetStore.defaultRootDirectory()) {
        self.rootDirectory = rootDirectory
    }

    public static func defaultRootDirectory() -> URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return appSupport.appendingPathComponent("Yumouse", isDirectory: true)
    }

    public var cursorSetsDirectory: URL {
        rootDirectory.appendingPathComponent("CursorSets", isDirectory: true)
    }

    public func save(_ cursorSet: CursorSet, capeDocument: CapeDocument? = nil) throws {
        let directory = directoryURL(for: cursorSet.id)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        if let capeDocument {
            try capeDocument.propertyListData().write(to: directory.appendingPathComponent(cursorSet.capePath ?? "cape.plist"), options: .atomic)
        }
        let data = try JSONEncoder.yumouse.encode(cursorSet)
        try data.write(to: directory.appendingPathComponent("metadata.json"), options: .atomic)
    }

    /// Saves a cursor set together with its canonical `.xms` bundle.
    public func save(_ cursorSet: CursorSet, xmsDocument: XMSDocument) throws {
        try save(cursorSet, xmsDocument: xmsDocument, capeDocument: nil)
    }

    /// Saves a cursor set with its `.xms` bundle and, optionally, a cape plist
    /// kept alongside for export/interop. Writes `metadata.json` once.
    public func save(_ cursorSet: CursorSet, xmsDocument: XMSDocument, capeDocument: CapeDocument?) throws {
        let directory = directoryURL(for: cursorSet.id)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try xmsDocument.write(to: directory.appendingPathComponent(cursorSet.xmsPath ?? "style.xms", isDirectory: true))
        if let capeDocument {
            try capeDocument.propertyListData().write(to: directory.appendingPathComponent(cursorSet.capePath ?? "cape.plist"), options: .atomic)
        }
        let data = try JSONEncoder.yumouse.encode(cursorSet)
        try data.write(to: directory.appendingPathComponent("metadata.json"), options: .atomic)
    }

    public func load(id: UUID) throws -> CursorSet {
        let url = directoryURL(for: id).appendingPathComponent("metadata.json")
        let data = try Data(contentsOf: url)
        return try JSONDecoder.yumouse.decode(CursorSet.self, from: data)
    }

    public func list() throws -> [CursorSet] {
        guard FileManager.default.fileExists(atPath: cursorSetsDirectory.path) else {
            return []
        }

        let directories = try FileManager.default.contentsOfDirectory(
            at: cursorSetsDirectory,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )

        let cursorSets = directories.compactMap { directory -> CursorSet? in
            guard (try? directory.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true else {
                return nil
            }
            let metadata = directory.appendingPathComponent("metadata.json")
            guard let data = try? Data(contentsOf: metadata) else { return nil }
            return try? JSONDecoder.yumouse.decode(CursorSet.self, from: data)
        }

        return cursorSets.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    public func delete(id: UUID) throws {
        let directory = directoryURL(for: id)
        if FileManager.default.fileExists(atPath: directory.path) {
            try FileManager.default.removeItem(at: directory)
        }
    }

    public func assetDirectory(for cursorSet: CursorSet) -> URL {
        directoryURL(for: cursorSet.id)
    }

    public func capeURL(for cursorSet: CursorSet) -> URL? {
        guard let capePath = cursorSet.capePath else { return nil }
        return directoryURL(for: cursorSet.id).appendingPathComponent(capePath)
    }

    /// URL of the cursor set's `.xms` bundle directory, if it has one.
    public func xmsURL(for cursorSet: CursorSet) -> URL? {
        guard let xmsPath = cursorSet.xmsPath else { return nil }
        return directoryURL(for: cursorSet.id).appendingPathComponent(xmsPath, isDirectory: true)
    }

    private func directoryURL(for id: UUID) -> URL {
        cursorSetsDirectory.appendingPathComponent(id.uuidString, isDirectory: true)
    }
}
