# Yumouse Foundation Implementation Plan / Yumouse 基础实现计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the first Yumouse vertical slice: a macOS 26+ SwiftUI app skeleton, Swift core model/storage/import facade, and a minimal helper boundary that can later call private CGS APIs.

**目标：** 构建 Yumouse 第一条垂直切片：macOS 26+ SwiftUI 应用骨架、Swift Core 模型/存储/导入 facade，以及后续接入私有 CGS API 的最小 helper 边界。

**Architecture:** Use a Swift Package with four targets: `YumouseApp` executable, `YumouseCore` library, `YumouseHelper` executable, and `YumouseCoreTests`. The app never calls private APIs directly; it talks to `YumouseCore`, which compiles payloads and delegates apply/restore to a helper client abstraction.

**架构：** 使用 Swift Package，包含四个 target：`YumouseApp` executable、`YumouseCore` library、`YumouseHelper` executable 和 `YumouseCoreTests`。App 不直接调用私有 API，只调用 `YumouseCore`，由 Core 编译 payload 并通过 helper client 抽象执行应用/恢复。

**Tech Stack:** Swift 6, SwiftUI, AppKit, XCTest, Foundation, Codable JSON storage, file-based Application Support storage.

**技术栈：** Swift 6、SwiftUI、AppKit、XCTest、Foundation、Codable JSON 存储、基于 Application Support 的文件存储。

---

## File Structure / 文件结构

Create these files under `/Users/yuxi/vscode源码/Yumouse`.

在 `/Users/yuxi/vscode源码/Yumouse` 下创建这些文件。

- `Package.swift`: SwiftPM project definition with app, core, helper, and test targets.
- `Sources/YumouseApp/YumouseApp.swift`: SwiftUI `@main` entry point.
- `Sources/YumouseApp/ContentView.swift`: Main library window skeleton.
- `Sources/YumouseCore/Model/CursorSet.swift`: Cursor set, cursor asset, frame, source, and role models.
- `Sources/YumouseCore/Storage/CursorSetStore.swift`: File-backed cursor set persistence.
- `Sources/YumouseCore/Import/ImportTypes.swift`: Shared import result, warning, and error types.
- `Sources/YumouseCore/Import/CapeImporter.swift`: Import-only `.cape` facade for old plist data.
- `Sources/YumouseCore/Import/WindowsCursorImporter.swift`: Windows cursor theme import facade.
- `Sources/YumouseCore/Helper/HelperClient.swift`: Swift abstraction for apply/restore.
- `Sources/YumouseCore/YumouseLibrary.swift`: App-facing facade combining storage/import/helper operations.
- `Sources/YumouseHelper/main.swift`: Minimal helper command entry.
- `Tests/YumouseCoreTests/CursorSetModelTests.swift`: Model tests.
- `Tests/YumouseCoreTests/CursorSetStoreTests.swift`: Storage tests.
- `Tests/YumouseCoreTests/ImporterFacadeTests.swift`: Import facade tests.
- `Tests/YumouseCoreTests/HelperClientTests.swift`: Helper payload/client tests.

---

### Task 1: Bootstrap Swift Package / 初始化 Swift Package

**Files:**
- Create: `Package.swift`
- Create: `Sources/YumouseApp/YumouseApp.swift`
- Create: `Sources/YumouseApp/ContentView.swift`
- Create: `Sources/YumouseHelper/main.swift`
- Create: `Tests/YumouseCoreTests/BootstrapTests.swift`

- [ ] **Step 1: Write the failing bootstrap test / 写失败测试**

Create `Tests/YumouseCoreTests/BootstrapTests.swift`:

```swift
import XCTest
@testable import YumouseCore

final class BootstrapTests: XCTestCase {
    func testCoreModuleExposesVersion() {
        XCTAssertEqual(YumouseVersion.current, "0.1.0")
    }
}
```

- [ ] **Step 2: Add package manifest / 添加 Package.swift**

Create `Package.swift`:

```swift
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Yumouse",
    platforms: [
        .macOS(.v26)
    ],
    products: [
        .executable(name: "YumouseApp", targets: ["YumouseApp"]),
        .library(name: "YumouseCore", targets: ["YumouseCore"]),
        .executable(name: "YumouseHelper", targets: ["YumouseHelper"])
    ],
    targets: [
        .executableTarget(
            name: "YumouseApp",
            dependencies: ["YumouseCore"]
        ),
        .target(
            name: "YumouseCore",
            dependencies: []
        ),
        .executableTarget(
            name: "YumouseHelper",
            dependencies: ["YumouseCore"]
        ),
        .testTarget(
            name: "YumouseCoreTests",
            dependencies: ["YumouseCore"]
        )
    ]
)
```

If the installed Xcode does not yet expose `.v26`, use `.macOS(.v15)` temporarily and add this comment above `platforms`: `// Switch to .v26 when the local SDK exposes macOS 26 in PackageDescription.` Do not add runtime support for older systems.

如果本机 Xcode 的 `PackageDescription` 还没有 `.v26`，临时使用 `.macOS(.v15)`，并在 `platforms` 上方加入注释：`// Switch to .v26 when the local SDK exposes macOS 26 in PackageDescription.` 不要添加旧系统运行时兼容逻辑。

- [ ] **Step 3: Add core version type / 添加 core 版本类型**

Create `Sources/YumouseCore/YumouseVersion.swift`:

```swift
public enum YumouseVersion {
    public static let current = "0.1.0"
}
```

- [ ] **Step 4: Add SwiftUI app entry / 添加 SwiftUI App 入口**

Create `Sources/YumouseApp/YumouseApp.swift`:

```swift
import SwiftUI
import YumouseCore

@main
struct YumouseApp: App {
    var body: some Scene {
        WindowGroup("Yumouse") {
            ContentView(library: .preview)
                .frame(minWidth: 920, minHeight: 620)
        }
    }
}
```

Create `Sources/YumouseApp/ContentView.swift`:

```swift
import SwiftUI
import YumouseCore

struct ContentView: View {
    let library: YumouseLibrary

    var body: some View {
        NavigationSplitView {
            List {
                Section("Cursor Sets") {
                    Text("No cursor sets imported yet")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Yumouse")
        } detail: {
            VStack(spacing: 16) {
                Image(systemName: "cursorarrow.motionlines")
                    .font(.system(size: 64))
                    .foregroundStyle(.secondary)
                Text("Import a cursor set to begin")
                    .font(.title2)
                Text("Yumouse supports .cape, .cur, .ani, and Windows .inf cursor themes.")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
```

- [ ] **Step 5: Add helper entry / 添加 helper 入口**

Create `Sources/YumouseHelper/main.swift`:

```swift
import Foundation

let command = CommandLine.arguments.dropFirst().first ?? "help"

switch command {
case "apply":
    print("YumouseHelper apply is not wired yet")
    exit(2)
case "restore":
    print("YumouseHelper restore is not wired yet")
    exit(2)
default:
    print("Usage: YumouseHelper apply|restore")
    exit(0)
}
```

- [ ] **Step 6: Add library preview facade / 添加预览 facade**

Create `Sources/YumouseCore/YumouseLibrary.swift`:

```swift
public struct YumouseLibrary: Sendable {
    public static let preview = YumouseLibrary()

    public init() {}
}
```

- [ ] **Step 7: Run tests / 运行测试**

Run: `swift test`

Expected: `BootstrapTests.testCoreModuleExposesVersion` passes.

- [ ] **Step 8: Build app and helper / 构建 app 和 helper**

Run: `swift build`

Expected: build completes without compiler errors.

- [ ] **Step 9: Commit / 提交**

```bash
git add Package.swift Sources Tests
git commit -m "feat: bootstrap Yumouse Swift package"
```

---

### Task 2: Core Cursor Models / Core 鼠标模型

**Files:**
- Create: `Sources/YumouseCore/Model/CursorSet.swift`
- Test: `Tests/YumouseCoreTests/CursorSetModelTests.swift`

- [ ] **Step 1: Write model tests / 写模型测试**

Create `Tests/YumouseCoreTests/CursorSetModelTests.swift`:

```swift
import XCTest
@testable import YumouseCore

final class CursorSetModelTests: XCTestCase {
    func testCursorSetRoundTripsThroughJSON() throws {
        let cursorSet = CursorSet(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
            name: "Shorekeeper",
            author: "Example Author",
            source: .windowsTheme(originalPath: "/tmp/theme"),
            cursors: [
                .arrow: CursorAsset(
                    role: .arrow,
                    hotspot: CodablePoint(x: 4, y: 5),
                    displaySize: CodableSize(width: 32, height: 32),
                    frames: [CursorFrame(imagePath: "frames/arrow-0.png", duration: 0.1)]
                )
            ]
        )

        let data = try JSONEncoder.yumouse.encode(cursorSet)
        let decoded = try JSONDecoder.yumouse.decode(CursorSet.self, from: data)

        XCTAssertEqual(decoded.id, cursorSet.id)
        XCTAssertEqual(decoded.name, "Shorekeeper")
        XCTAssertEqual(decoded.cursors[.arrow]?.hotspot.x, 4)
        XCTAssertEqual(decoded.cursors[.arrow]?.frames.first?.duration, 0.1)
    }

    func testSystemCursorRoleRawValuesStayStable() {
        XCTAssertEqual(SystemCursorRole.arrow.rawValue, "arrow")
        XCTAssertEqual(SystemCursorRole.iBeam.rawValue, "ibeam")
        XCTAssertEqual(SystemCursorRole.pointingHand.rawValue, "pointingHand")
    }
}
```

- [ ] **Step 2: Run tests to verify failure / 运行测试确认失败**

Run: `swift test --filter CursorSetModelTests`

Expected: compile fails because `CursorSet`, `SystemCursorRole`, `CodablePoint`, `CodableSize`, and JSON helpers do not exist.

- [ ] **Step 3: Implement models / 实现模型**

Create `Sources/YumouseCore/Model/CursorSet.swift`:

```swift
import Foundation

public struct CursorSet: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var name: String
    public var author: String?
    public var source: CursorSetSource
    public var cursors: [SystemCursorRole: CursorAsset]

    public init(
        id: UUID = UUID(),
        name: String,
        author: String? = nil,
        source: CursorSetSource,
        cursors: [SystemCursorRole: CursorAsset]
    ) {
        self.id = id
        self.name = name
        self.author = author
        self.source = source
        self.cursors = cursors
    }
}

public enum CursorSetSource: Codable, Equatable, Sendable {
    case cape(originalPath: String)
    case windowsTheme(originalPath: String)
    case singleCursor(originalPath: String)
    case yumouse
}

public enum SystemCursorRole: String, Codable, CaseIterable, Hashable, Sendable {
    case arrow
    case iBeam = "ibeam"
    case pointingHand
    case crosshair
    case closedHand
    case openHand
    case resizeLeftRight
    case resizeUpDown
    case busy
}

public struct CursorAsset: Codable, Equatable, Sendable {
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
}

public struct CursorFrame: Codable, Equatable, Sendable {
    public var imagePath: String
    public var duration: TimeInterval

    public init(imagePath: String, duration: TimeInterval) {
        self.imagePath = imagePath
        self.duration = duration
    }
}

public struct CodablePoint: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

public struct CodableSize: Codable, Equatable, Sendable {
    public var width: Double
    public var height: Double

    public init(width: Double, height: Double) {
        self.width = width
        self.height = height
    }
}

public extension JSONEncoder {
    static var yumouse: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}

public extension JSONDecoder {
    static var yumouse: JSONDecoder {
        JSONDecoder()
    }
}
```

- [ ] **Step 4: Run tests / 运行测试**

Run: `swift test --filter CursorSetModelTests`

Expected: all `CursorSetModelTests` pass.

- [ ] **Step 5: Commit / 提交**

```bash
git add Sources/YumouseCore/Model/CursorSet.swift Tests/YumouseCoreTests/CursorSetModelTests.swift
git commit -m "feat: add Yumouse cursor models"
```

---

### Task 3: File-Backed Cursor Set Storage / 文件存储

**Files:**
- Create: `Sources/YumouseCore/Storage/CursorSetStore.swift`
- Test: `Tests/YumouseCoreTests/CursorSetStoreTests.swift`

- [ ] **Step 1: Write storage tests / 写存储测试**

Create `Tests/YumouseCoreTests/CursorSetStoreTests.swift`:

```swift
import XCTest
@testable import YumouseCore

final class CursorSetStoreTests: XCTestCase {
    func testSaveAndLoadCursorSet() throws {
        let root = temporaryDirectory()
        let store = CursorSetStore(rootDirectory: root)
        let cursorSet = CursorSet(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!,
            name: "Test Set",
            source: .yumouse,
            cursors: [:]
        )

        try store.save(cursorSet)

        let loaded = try store.load(id: cursorSet.id)
        XCTAssertEqual(loaded, cursorSet)
    }

    func testListCursorSetsSortsByName() throws {
        let root = temporaryDirectory()
        let store = CursorSetStore(rootDirectory: root)

        try store.save(CursorSet(name: "Zeta", source: .yumouse, cursors: [:]))
        try store.save(CursorSet(name: "Alpha", source: .yumouse, cursors: [:]))

        XCTAssertEqual(try store.list().map(\.name), ["Alpha", "Zeta"])
    }

    func testDeleteCursorSetRemovesDirectory() throws {
        let root = temporaryDirectory()
        let store = CursorSetStore(rootDirectory: root)
        let cursorSet = CursorSet(name: "Delete Me", source: .yumouse, cursors: [:])
        try store.save(cursorSet)

        try store.delete(id: cursorSet.id)

        XCTAssertThrowsError(try store.load(id: cursorSet.id))
    }

    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("YumouseTests")
            .appendingPathComponent(UUID().uuidString)
    }
}
```

- [ ] **Step 2: Run tests to verify failure / 运行测试确认失败**

Run: `swift test --filter CursorSetStoreTests`

Expected: compile fails because `CursorSetStore` does not exist.

- [ ] **Step 3: Implement storage / 实现存储**

Create `Sources/YumouseCore/Storage/CursorSetStore.swift`:

```swift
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

    public func save(_ cursorSet: CursorSet) throws {
        let directory = directoryURL(for: cursorSet.id)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let data = try JSONEncoder.yumouse.encode(cursorSet)
        try data.write(to: directory.appendingPathComponent("metadata.json"), options: .atomic)
    }

    public func load(id: UUID) throws -> CursorSet {
        let url = directoryURL(for: id).appendingPathComponent("metadata.json")
        let data = try Data(contentsOf: url)
        return try JSONDecoder.yumouse.decode(CursorSet.self, from: data)
    }

    public func list() throws -> [CursorSet] {
        guard FileManager.default.fileExists(atPath: rootDirectory.path) else {
            return []
        }

        let directories = try FileManager.default.contentsOfDirectory(
            at: rootDirectory,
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

    private func directoryURL(for id: UUID) -> URL {
        rootDirectory.appendingPathComponent("CursorSets", isDirectory: true)
            .appendingPathComponent(id.uuidString, isDirectory: true)
    }
}
```

- [ ] **Step 4: Fix list root path bug / 修复 list 根目录路径问题**

Modify `list()` in `CursorSetStore.swift` so it reads from `rootDirectory/CursorSets` instead of `rootDirectory`:

```swift
    public func list() throws -> [CursorSet] {
        let cursorSetsDirectory = rootDirectory.appendingPathComponent("CursorSets", isDirectory: true)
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
```

- [ ] **Step 5: Run tests / 运行测试**

Run: `swift test --filter CursorSetStoreTests`

Expected: all `CursorSetStoreTests` pass.

- [ ] **Step 6: Commit / 提交**

```bash
git add Sources/YumouseCore/Storage/CursorSetStore.swift Tests/YumouseCoreTests/CursorSetStoreTests.swift
git commit -m "feat: add cursor set file storage"
```

---

### Task 4: Import Result Types And Facades / 导入结果类型与 Facade

**Files:**
- Create: `Sources/YumouseCore/Import/ImportTypes.swift`
- Create: `Sources/YumouseCore/Import/CapeImporter.swift`
- Create: `Sources/YumouseCore/Import/WindowsCursorImporter.swift`
- Test: `Tests/YumouseCoreTests/ImporterFacadeTests.swift`

- [ ] **Step 1: Write importer facade tests / 写 importer facade 测试**

Create `Tests/YumouseCoreTests/ImporterFacadeTests.swift`:

```swift
import XCTest
@testable import YumouseCore

final class ImporterFacadeTests: XCTestCase {
    func testCapeImporterRejectsMissingFile() {
        let importer = CapeImporter()
        let result = importer.importCape(at: URL(fileURLWithPath: "/tmp/does-not-exist.cape"))

        XCTAssertNil(result.cursorSet)
        XCTAssertEqual(result.errors, [.fileNotFound("/tmp/does-not-exist.cape")])
    }

    func testWindowsImporterRejectsMissingPath() {
        let importer = WindowsCursorImporter()
        let result = importer.importCursorTheme(at: URL(fileURLWithPath: "/tmp/missing-theme"))

        XCTAssertNil(result.cursorSet)
        XCTAssertEqual(result.errors, [.fileNotFound("/tmp/missing-theme")])
    }

    func testImportResultSuccessConvenience() {
        let cursorSet = CursorSet(name: "Imported", source: .yumouse, cursors: [:])
        let result = ImportResult(cursorSet: cursorSet, warnings: [.skippedRole("help")], errors: [])

        XCTAssertTrue(result.succeeded)
        XCTAssertEqual(result.warnings, [.skippedRole("help")])
    }
}
```

- [ ] **Step 2: Run tests to verify failure / 运行测试确认失败**

Run: `swift test --filter ImporterFacadeTests`

Expected: compile fails because import types and importer facades do not exist.

- [ ] **Step 3: Implement import types / 实现导入类型**

Create `Sources/YumouseCore/Import/ImportTypes.swift`:

```swift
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
```

- [ ] **Step 4: Implement `.cape` facade / 实现 `.cape` facade**

Create `Sources/YumouseCore/Import/CapeImporter.swift`:

```swift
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
        return ImportResult(cursorSet: cursorSet)
    }
}
```

- [ ] **Step 5: Implement Windows facade / 实现 Windows facade**

Create `Sources/YumouseCore/Import/WindowsCursorImporter.swift`:

```swift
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
            return ImportResult(cursorSet: cursorSet, warnings: [.skippedRole("defaulted-to-arrow")])
        }

        var isDirectory: ObjCBool = false
        if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory), isDirectory.boolValue {
            let cursorSet = CursorSet(
                name: url.lastPathComponent,
                source: .windowsTheme(originalPath: url.path),
                cursors: [:]
            )
            return ImportResult(cursorSet: cursorSet)
        }

        return ImportResult(cursorSet: nil, errors: [.unsupportedFileType(extensionName)])
    }
}
```

- [ ] **Step 6: Run tests / 运行测试**

Run: `swift test --filter ImporterFacadeTests`

Expected: all `ImporterFacadeTests` pass.

- [ ] **Step 7: Commit / 提交**

```bash
git add Sources/YumouseCore/Import Tests/YumouseCoreTests/ImporterFacadeTests.swift
git commit -m "feat: add import result facades"
```

---

### Task 5: Helper Client Boundary / Helper Client 边界

**Files:**
- Create: `Sources/YumouseCore/Helper/HelperClient.swift`
- Test: `Tests/YumouseCoreTests/HelperClientTests.swift`

- [ ] **Step 1: Write helper client tests / 写 helper client 测试**

Create `Tests/YumouseCoreTests/HelperClientTests.swift`:

```swift
import XCTest
@testable import YumouseCore

final class HelperClientTests: XCTestCase {
    func testCompiledPayloadContainsCursorRoles() throws {
        let cursorSet = CursorSet(
            name: "Payload",
            source: .yumouse,
            cursors: [
                .arrow: CursorAsset(
                    role: .arrow,
                    hotspot: CodablePoint(x: 1, y: 2),
                    displaySize: CodableSize(width: 32, height: 32),
                    frames: [CursorFrame(imagePath: "frames/arrow-0.png", duration: 0.1)]
                )
            ]
        )

        let payload = try HelperPayload(cursorSet: cursorSet)

        XCTAssertEqual(payload.cursorSetName, "Payload")
        XCTAssertEqual(payload.cursors.map(\.role), [.arrow])
    }

    func testMockHelperClientRecordsApplyAndRestore() async throws {
        let client = MockHelperClient()
        let payload = HelperPayload(cursorSetName: "Mock", cursors: [])

        try await client.apply(payload)
        try await client.restoreDefaults()

        XCTAssertEqual(await client.events, [.apply("Mock"), .restore])
    }
}
```

- [ ] **Step 2: Run tests to verify failure / 运行测试确认失败**

Run: `swift test --filter HelperClientTests`

Expected: compile fails because helper client types do not exist.

- [ ] **Step 3: Implement helper types / 实现 helper 类型**

Create `Sources/YumouseCore/Helper/HelperClient.swift`:

```swift
import Foundation

public struct HelperPayload: Codable, Equatable, Sendable {
    public var cursorSetName: String
    public var cursors: [HelperCursorPayload]

    public init(cursorSetName: String, cursors: [HelperCursorPayload]) {
        self.cursorSetName = cursorSetName
        self.cursors = cursors
    }

    public init(cursorSet: CursorSet) throws {
        self.cursorSetName = cursorSet.name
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
    func apply(_ payload: HelperPayload) async throws
    func restoreDefaults() async throws
}

public actor MockHelperClient: HelperClient {
    public enum Event: Equatable, Sendable {
        case apply(String)
        case restore
    }

    public private(set) var events: [Event] = []

    public init() {}

    public func apply(_ payload: HelperPayload) async throws {
        events.append(.apply(payload.cursorSetName))
    }

    public func restoreDefaults() async throws {
        events.append(.restore)
    }
}
```

- [ ] **Step 4: Run tests / 运行测试**

Run: `swift test --filter HelperClientTests`

Expected: all `HelperClientTests` pass.

- [ ] **Step 5: Commit / 提交**

```bash
git add Sources/YumouseCore/Helper/HelperClient.swift Tests/YumouseCoreTests/HelperClientTests.swift
git commit -m "feat: define helper client boundary"
```

---

### Task 6: App-Facing YumouseLibrary Facade / App 使用的 YumouseLibrary Facade

**Files:**
- Modify: `Sources/YumouseCore/YumouseLibrary.swift`
- Create: `Tests/YumouseCoreTests/YumouseLibraryTests.swift`

- [ ] **Step 1: Write facade tests / 写 facade 测试**

Create `Tests/YumouseCoreTests/YumouseLibraryTests.swift`:

```swift
import XCTest
@testable import YumouseCore

final class YumouseLibraryTests: XCTestCase {
    func testImportCapeStoresImportedCursorSet() throws {
        let root = temporaryDirectory()
        let capeURL = root.appendingPathComponent("Example.cape")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let cape: NSDictionary = ["CapeName": "Example Cape", "Author": "Tester"]
        cape.write(to: capeURL, atomically: true)

        let library = YumouseLibrary(store: CursorSetStore(rootDirectory: root), helperClient: MockHelperClient())
        let result = try library.importCape(at: capeURL)

        XCTAssertTrue(result.succeeded)
        XCTAssertEqual(try library.listCursorSets().map(\.name), ["Example Cape"])
    }

    func testApplyUsesHelperClient() async throws {
        let root = temporaryDirectory()
        let helper = MockHelperClient()
        let library = YumouseLibrary(store: CursorSetStore(rootDirectory: root), helperClient: helper)
        let cursorSet = CursorSet(name: "Apply Me", source: .yumouse, cursors: [:])
        try library.save(cursorSet)

        try await library.apply(cursorSet)

        XCTAssertEqual(await helper.events, [.apply("Apply Me")])
    }

    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("YumouseLibraryTests")
            .appendingPathComponent(UUID().uuidString)
    }
}
```

- [ ] **Step 2: Run tests to verify failure / 运行测试确认失败**

Run: `swift test --filter YumouseLibraryTests`

Expected: compile fails because `YumouseLibrary` does not expose the required initializer and methods.

- [ ] **Step 3: Implement facade / 实现 facade**

Replace `Sources/YumouseCore/YumouseLibrary.swift` with:

```swift
import Foundation

public struct YumouseLibrary: Sendable {
    public static let preview = YumouseLibrary(store: CursorSetStore(), helperClient: MockHelperClient())

    private let store: CursorSetStore
    private let helperClient: any HelperClient

    public init(store: CursorSetStore = CursorSetStore(), helperClient: any HelperClient = MockHelperClient()) {
        self.store = store
        self.helperClient = helperClient
    }

    public func listCursorSets() throws -> [CursorSet] {
        try store.list()
    }

    public func save(_ cursorSet: CursorSet) throws {
        try store.save(cursorSet)
    }

    @discardableResult
    public func importCape(at url: URL) throws -> ImportResult {
        let result = CapeImporter().importCape(at: url)
        if let cursorSet = result.cursorSet, result.errors.isEmpty {
            try store.save(cursorSet)
        }
        return result
    }

    @discardableResult
    public func importWindowsCursorTheme(at url: URL) throws -> ImportResult {
        let result = WindowsCursorImporter().importCursorTheme(at: url)
        if let cursorSet = result.cursorSet, result.errors.isEmpty {
            try store.save(cursorSet)
        }
        return result
    }

    public func apply(_ cursorSet: CursorSet) async throws {
        let payload = try HelperPayload(cursorSet: cursorSet)
        try await helperClient.apply(payload)
    }

    public func restoreDefaults() async throws {
        try await helperClient.restoreDefaults()
    }
}
```

- [ ] **Step 4: Run facade tests / 运行 facade 测试**

Run: `swift test --filter YumouseLibraryTests`

Expected: all `YumouseLibraryTests` pass.

- [ ] **Step 5: Run full test suite / 运行完整测试**

Run: `swift test`

Expected: all tests pass.

- [ ] **Step 6: Commit / 提交**

```bash
git add Sources/YumouseCore/YumouseLibrary.swift Tests/YumouseCoreTests/YumouseLibraryTests.swift
git commit -m "feat: add Yumouse library facade"
```

---

### Task 7: Wire Basic SwiftUI Library UI / 接入基础 SwiftUI Library UI

**Files:**
- Modify: `Sources/YumouseApp/ContentView.swift`
- Modify: `Sources/YumouseApp/YumouseApp.swift`

- [ ] **Step 1: Replace ContentView with stateful library UI / 替换为有状态 UI**

Replace `Sources/YumouseApp/ContentView.swift` with:

```swift
import SwiftUI
import YumouseCore

@MainActor
final class LibraryViewModel: ObservableObject {
    @Published var cursorSets: [CursorSet] = []
    @Published var selectedCursorSet: CursorSet?
    @Published var message: String?

    private let library: YumouseLibrary

    init(library: YumouseLibrary) {
        self.library = library
        reload()
    }

    func reload() {
        do {
            cursorSets = try library.listCursorSets()
            if selectedCursorSet == nil {
                selectedCursorSet = cursorSets.first
            }
        } catch {
            message = error.localizedDescription
        }
    }

    func applySelected() {
        guard let selectedCursorSet else { return }
        Task {
            do {
                try await library.apply(selectedCursorSet)
                message = "Applied \(selectedCursorSet.name)"
            } catch {
                message = error.localizedDescription
            }
        }
    }

    func restoreDefaults() {
        Task {
            do {
                try await library.restoreDefaults()
                message = "Restored default cursor"
            } catch {
                message = error.localizedDescription
            }
        }
    }
}

struct ContentView: View {
    @StateObject private var viewModel: LibraryViewModel

    init(library: YumouseLibrary) {
        _viewModel = StateObject(wrappedValue: LibraryViewModel(library: library))
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $viewModel.selectedCursorSet) {
                Section("Cursor Sets") {
                    ForEach(viewModel.cursorSets) { cursorSet in
                        Text(cursorSet.name)
                            .tag(Optional(cursorSet))
                    }

                    if viewModel.cursorSets.isEmpty {
                        Text("No cursor sets imported yet")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Yumouse")
            .toolbar {
                Button("Reload") { viewModel.reload() }
            }
        } detail: {
            VStack(spacing: 16) {
                if let cursorSet = viewModel.selectedCursorSet {
                    Text(cursorSet.name)
                        .font(.largeTitle)
                    Text("\(cursorSet.cursors.count) cursor roles")
                        .foregroundStyle(.secondary)
                    HStack {
                        Button("Apply") { viewModel.applySelected() }
                        Button("Restore") { viewModel.restoreDefaults() }
                    }
                } else {
                    Image(systemName: "cursorarrow.motionlines")
                        .font(.system(size: 64))
                        .foregroundStyle(.secondary)
                    Text("Import a cursor set to begin")
                        .font(.title2)
                    Text("Yumouse supports .cape, .cur, .ani, and Windows .inf cursor themes.")
                        .foregroundStyle(.secondary)
                }

                if let message = viewModel.message {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding()
        }
    }
}
```

- [ ] **Step 2: Ensure `CursorSet` is hashable / 确保 CursorSet 可作为 selection tag**

Modify `CursorSet` declaration in `Sources/YumouseCore/Model/CursorSet.swift`:

```swift
public struct CursorSet: Codable, Identifiable, Equatable, Hashable, Sendable {
```

Also add `Hashable` to related model types:

```swift
public enum CursorSetSource: Codable, Equatable, Hashable, Sendable { ... }
public struct CursorAsset: Codable, Equatable, Hashable, Sendable { ... }
public struct CursorFrame: Codable, Equatable, Hashable, Sendable { ... }
public struct CodablePoint: Codable, Equatable, Hashable, Sendable { ... }
public struct CodableSize: Codable, Equatable, Hashable, Sendable { ... }
```

- [ ] **Step 3: Build / 构建**

Run: `swift build`

Expected: build succeeds.

- [ ] **Step 4: Run tests / 运行测试**

Run: `swift test`

Expected: all tests pass.

- [ ] **Step 5: Commit / 提交**

```bash
git add Sources/YumouseApp Sources/YumouseCore/Model/CursorSet.swift
git commit -m "feat: wire basic SwiftUI library UI"
```

---

### Task 8: Document Phase 1 Limits / 记录第一阶段边界

**Files:**
- Modify: `README.md`
- Create: `docs/architecture.md`

- [ ] **Step 1: Add architecture document / 添加架构文档**

Create `docs/architecture.md`:

```markdown
# Yumouse Architecture / Yumouse 架构

Yumouse is split into three boundaries.

Yumouse 分为三个边界。

## YumouseApp

SwiftUI UI layer. It displays cursor sets, starts import flows, and triggers apply/restore through `YumouseLibrary`.

SwiftUI UI 层。负责显示鼠标样式集合、启动导入流程，并通过 `YumouseLibrary` 触发应用/恢复。

## YumouseCore

Swift business logic. It owns models, file storage, import facades, and helper payload compilation.

Swift 业务逻辑层。负责模型、文件存储、导入 facade 和 helper payload 编译。

## YumouseHelper

Minimal helper boundary. Phase 1 only defines the boundary. Private CGS cursor registration is wired in a later implementation phase.

最小 helper 边界。第一阶段只定义边界；私有 CGS 鼠标注册会在后续实现阶段接入。
```

- [ ] **Step 2: Update README phase note / 更新 README 阶段说明**

Append to `README.md`:

```markdown

## Phase 1 / 第一阶段

Phase 1 establishes the Swift package, SwiftUI app shell, Swift core model/storage layer, import facades, and helper boundary. Real CUR/ANI/INF decoding and private CGS cursor registration are implemented in follow-up phases.

第一阶段建立 Swift package、SwiftUI 应用壳、Swift Core 模型/存储层、导入 facade 和 helper 边界。真实 CUR/ANI/INF 解码和私有 CGS 鼠标注册会在后续阶段实现。
```

- [ ] **Step 3: Verify docs and repository state / 验证文档和仓库状态**

Run: `git diff --stat`

Expected: only `README.md` and `docs/architecture.md` changed.

- [ ] **Step 4: Commit / 提交**

```bash
git add README.md docs/architecture.md
git commit -m "docs: document Yumouse phase 1 architecture"
```

---

## Final Verification / 最终验证

- [ ] Run: `swift test`

Expected: all tests pass.

- [ ] Run: `swift build`

Expected: app, core, and helper targets build without errors.

- [ ] Run: `git status --short --branch`

Expected: clean working tree on `main`.

- [ ] Run: `git log --oneline -10`

Expected: shows one commit per completed task, with the latest docs commit last.

---

## Spec Coverage Review / 规格覆盖自查

- macOS 26+ strategy: Task 1 sets package platform and documents SDK fallback only for compile-time package support.
- SwiftUI full-window app: Tasks 1 and 7 create and wire the SwiftUI app shell.
- Swift core model/storage: Tasks 2 and 3 implement Codable models and file storage.
- Import compatibility boundary: Task 4 adds `.cape` and Windows import facades.
- Helper boundary: Task 5 defines helper payload and client abstraction; Task 1 adds helper executable.
- App/Core integration: Task 6 connects store, importers, and helper through `YumouseLibrary`.
- Documentation and bilingual project context: Task 8 records Phase 1 limits and architecture.
- Real CUR/ANI/INF decoding and private CGS registration: explicitly deferred to follow-up phases after the foundation is buildable and tested.
