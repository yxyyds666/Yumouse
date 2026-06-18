import Foundation

public struct HelperPayload: Codable, Equatable, Sendable {
    public var cursorSetName: String
    public var assetDirectoryPath: String?
    public var cursors: [HelperCursorPayload]

    public init(cursorSetName: String, assetDirectoryPath: String? = nil, cursors: [HelperCursorPayload]) {
        self.cursorSetName = cursorSetName
        self.assetDirectoryPath = assetDirectoryPath
        self.cursors = cursors
    }

    public init(cursorSet: CursorSet, assetDirectory: URL? = nil) throws {
        self.cursorSetName = cursorSet.name
        self.assetDirectoryPath = assetDirectory?.path
        self.cursors = cursorSet.cursors.values
            .sorted { $0.role.rawValue < $1.role.rawValue }
            .map { HelperCursorPayload(asset: $0) }
    }
}

public struct HelperCursorPayload: Codable, Equatable, Sendable {
    public var role: SystemCursorRole
    public var hotspot: CodablePoint
    public var displaySize: CodableSize
    public var frames: [CursorFrame]

    public init(role: SystemCursorRole, hotspot: CodablePoint, displaySize: CodableSize, frames: [CursorFrame]) {
        self.role = role
        self.hotspot = hotspot
        self.displaySize = displaySize
        self.frames = frames
    }

    public init(asset: CursorAsset) {
        self.init(role: asset.role, hotspot: asset.hotspot, displaySize: asset.displaySize, frames: asset.frames)
    }
}

public protocol HelperClient: Sendable {
    func applyXMS(at url: URL) async throws
    func applyCape(at url: URL) async throws
    func apply(_ payload: HelperPayload) async throws
    func restoreDefaults() async throws
}

public enum HelperExecutionError: Error, Equatable, LocalizedError, Sendable {
    case executableNotFound(String)
    case failed(command: String, status: Int32, output: String)

    public var errorDescription: String? {
        switch self {
        case .executableNotFound(let path):
            "Yumouse helper executable not found at \(path)."
        case .failed(let command, let status, let output):
            "Yumouse helper command '\(command)' failed with status \(status): \(output)"
        }
    }
}

public struct ProcessHelperClient: HelperClient {
    public var executableURL: URL

    public init(executableURL: URL) {
        self.executableURL = executableURL
    }

    public func applyCape(at url: URL) async throws {
        try run(command: "apply-cape", arguments: [url.path])
    }

    public func applyXMS(at url: URL) async throws {
        try run(command: "apply-xms", arguments: [url.path])
    }

    public func apply(_ payload: HelperPayload) async throws {
        let payloadURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("YumouseHelperPayload-")
            .appendingPathExtension(UUID().uuidString)
            .appendingPathExtension("json")
        let data = try JSONEncoder.yumouse.encode(payload)
        try data.write(to: payloadURL, options: .atomic)
        defer { try? FileManager.default.removeItem(at: payloadURL) }
        try run(command: "apply", arguments: [payloadURL.path])
    }

    public func restoreDefaults() async throws {
        try run(command: "restore", arguments: [])
    }

    private func run(command: String, arguments: [String]) throws {
        guard FileManager.default.isExecutableFile(atPath: executableURL.path) else {
            throw HelperExecutionError.executableNotFound(executableURL.path)
        }

        let process = Process()
        let pipe = Pipe()
        process.executableURL = executableURL
        process.arguments = [command] + arguments
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        process.waitUntilExit()

        let outputData = pipe.fileHandleForReading.readDataToEndOfFile()
        let output = String(data: outputData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        print("[helper] \(output)")
        guard process.terminationStatus == 0 else {
            throw HelperExecutionError.failed(command: command, status: process.terminationStatus, output: output)
        }
    }
}

public actor MockHelperClient: HelperClient {
    public enum Event: Equatable, Sendable {
        case applyXMS(String)
        case applyCape(String)
        case apply(String)
        case restore
    }

    public private(set) var events: [Event] = []

    public init() {}

    public func applyXMS(at url: URL) async throws {
        events.append(.applyXMS(url.path))
    }

    public func applyCape(at url: URL) async throws {
        events.append(.applyCape(url.path))
    }

    public func apply(_ payload: HelperPayload) async throws {
        events.append(.apply(payload.cursorSetName))
    }

    public func restoreDefaults() async throws {
        events.append(.restore)
    }
}
