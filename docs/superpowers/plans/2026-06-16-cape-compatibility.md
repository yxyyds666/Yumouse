# Cape Compatibility Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make Mousecape `.cape` the canonical conversion and application format for Yumouse.

**Architecture:** Add a focused cape model/serializer, convert Windows cursor themes into cape data, store a canonical cape file beside Yumouse metadata, and change apply to pass cape data to the helper. Keep the current SwiftUI shell and preview model while replacing the unstable custom apply boundary.

**Tech Stack:** Swift Package Manager, Swift, AppKit, XCTest, Objective-C CGS bridge, property list serialization.

---

## File Structure

- Create: `Sources/YumouseCore/Cape/CapeDocument.swift`
  - Defines a small Mousecape-compatible cape model and plist read/write helpers.
- Create: `Sources/YumouseCore/Cape/CapeCursorIdentifierMapper.swift`
  - Holds explicit mappings from Yumouse/Windows roles to Mousecape cursor identifiers. No fuzzy string matching.
- Create: `Sources/YumouseCore/Cape/CapeDocumentBuilder.swift`
  - Builds cape documents from parsed Windows cursor frames and from existing `CursorSet` previews where needed.
- Modify: `Sources/YumouseCore/Import/CapeImporter.swift`
  - Preserve/import canonical cape data while still extracting Yumouse preview assets.
- Modify: `Sources/YumouseCore/Import/WindowsCursorImporter.swift`
  - Generate and return cape data for Windows themes in addition to preview `CursorSet` data.
- Modify: `Sources/YumouseCore/Model/CursorSet.swift`
  - Add a stable reference to the stored cape file path.
- Modify: `Sources/YumouseCore/Storage/CursorSetStore.swift`
  - Save/load `cape.plist` or copied `.cape` beside `metadata.json`.
- Modify: `Sources/YumouseCore/Helper/HelperClient.swift`
  - Replace custom cursor payload apply with cape-path apply.
- Modify: `Sources/YumouseCore/YumouseLibrary.swift`
  - Apply the stored cape file. Add export method for `.cape` conversion.
- Modify: `Sources/YumouseHelper/main.swift`
  - Decode and apply cape plist instead of `HelperPayload` cursor arrays.
- Modify: `Sources/YumouseApp/ContentView.swift`
  - Wire conversion/export action once the library API exists.
- Tests:
  - `Tests/YumouseCoreTests/CapeDocumentTests.swift`
  - `Tests/YumouseCoreTests/CapeConversionTests.swift`
  - `Tests/YumouseCoreTests/CursorSetStoreTests.swift`
  - `Tests/YumouseCoreTests/HelperClientTests.swift`
  - `Tests/YumouseCoreTests/ImporterFacadeTests.swift`
  - `Tests/YumouseCoreTests/CGSBridgeSourceTests.swift`
  - `Tests/YumouseCoreTests/HelperSourceTests.swift`

Do not commit during execution unless the user explicitly asks for commits.

---

### Task 1: Add Cape Document Model And Plist Round Trip

**Files:**
- Create: `Sources/YumouseCore/Cape/CapeDocument.swift`
- Test: `Tests/YumouseCoreTests/CapeDocumentTests.swift`

- [ ] **Step 1: Write failing cape round-trip test**

Create `Tests/YumouseCoreTests/CapeDocumentTests.swift`:

```swift
import XCTest
@testable import YumouseCore

final class CapeDocumentTests: XCTestCase {
    func testCapeDocumentWritesMousecapeFieldNames() throws {
        let imageData = Data([0x89, 0x50, 0x4E, 0x47])
        let document = CapeDocument(
            name: "Converted Theme",
            author: "Yumouse",
            cursors: [
                "com.apple.coregraphics.Arrow": CapeCursor(
                    frameCount: 1,
                    frameDuration: 0.2,
                    hotSpotX: 1,
                    hotSpotY: 2,
                    pointsWide: 32,
                    pointsHigh: 32,
                    representations: [imageData]
                )
            ]
        )

        let data = try document.propertyListData()
        let plist = try XCTUnwrap(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        XCTAssertEqual(plist["CapeName"] as? String, "Converted Theme")
        XCTAssertEqual(plist["Author"] as? String, "Yumouse")
        let cursors = try XCTUnwrap(plist["Cursors"] as? [String: Any])
        let arrow = try XCTUnwrap(cursors["com.apple.coregraphics.Arrow"] as? [String: Any])
        XCTAssertEqual((arrow["FrameCount"] as? NSNumber)?.intValue, 1)
        XCTAssertEqual((arrow["FrameDuration"] as? NSNumber)?.doubleValue, 0.2)
        XCTAssertEqual((arrow["HotSpotX"] as? NSNumber)?.doubleValue, 1)
        XCTAssertEqual((arrow["HotSpotY"] as? NSNumber)?.doubleValue, 2)
        XCTAssertEqual((arrow["PointsWide"] as? NSNumber)?.doubleValue, 32)
        XCTAssertEqual((arrow["PointsHigh"] as? NSNumber)?.doubleValue, 32)
        XCTAssertEqual(arrow["Representations"] as? [Data], [imageData])
    }

    func testCapeDocumentReadsMousecapeFieldNames() throws {
        let plist: [String: Any] = [
            "CapeName": "Imported Cape",
            "Author": "Mousecape",
            "Cursors": [
                "com.apple.coregraphics.Arrow": [
                    "FrameCount": 1,
                    "FrameDuration": 0.1,
                    "HotSpotX": 3,
                    "HotSpotY": 4,
                    "PointsWide": 32,
                    "PointsHigh": 32,
                    "Representations": [Data([1, 2, 3])]
                ]
            ]
        ]
        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)

        let document = try CapeDocument(propertyListData: data)

        XCTAssertEqual(document.name, "Imported Cape")
        XCTAssertEqual(document.author, "Mousecape")
        XCTAssertEqual(document.cursors["com.apple.coregraphics.Arrow"]?.hotSpotX, 3)
    }
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `swift test --filter CapeDocumentTests`

Expected: FAIL because `CapeDocument` and `CapeCursor` do not exist.

- [ ] **Step 3: Implement cape model**

Create `Sources/YumouseCore/Cape/CapeDocument.swift`:

```swift
import Foundation

public struct CapeDocument: Equatable, Sendable {
    public var name: String
    public var author: String?
    public var version: Double
    public var cursors: [String: CapeCursor]

    public init(name: String, author: String? = nil, version: Double = 2.0, cursors: [String: CapeCursor]) {
        self.name = name
        self.author = author
        self.version = version
        self.cursors = cursors
    }

    public init(propertyListData data: Data) throws {
        guard let plist = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else {
            throw ImportError.invalidCape("Unable to read cape plist")
        }
        let name = plist["CapeName"] as? String ?? "Untitled Cape"
        let author = plist["Author"] as? String
        let version = (plist["Version"] as? NSNumber)?.doubleValue ?? 2.0
        let rawCursors = plist["Cursors"] as? [String: Any] ?? [:]
        var cursors: [String: CapeCursor] = [:]
        for (identifier, value) in rawCursors {
            guard let cursor = value as? [String: Any] else { continue }
            cursors[identifier] = try CapeCursor(dictionary: cursor)
        }
        self.init(name: name, author: author, version: version, cursors: cursors)
    }

    public func propertyListData() throws -> Data {
        try PropertyListSerialization.data(fromPropertyList: propertyList(), format: .xml, options: 0)
    }

    public func propertyList() -> [String: Any] {
        var result: [String: Any] = [
            "CapeName": name,
            "Version": version,
            "Cursors": cursors.mapValues { $0.dictionary() }
        ]
        if let author {
            result["Author"] = author
        }
        return result
    }
}

public struct CapeCursor: Equatable, Sendable {
    public var frameCount: Int
    public var frameDuration: TimeInterval
    public var hotSpotX: Double
    public var hotSpotY: Double
    public var pointsWide: Double
    public var pointsHigh: Double
    public var representations: [Data]

    public init(frameCount: Int, frameDuration: TimeInterval, hotSpotX: Double, hotSpotY: Double, pointsWide: Double, pointsHigh: Double, representations: [Data]) {
        self.frameCount = frameCount
        self.frameDuration = frameDuration
        self.hotSpotX = hotSpotX
        self.hotSpotY = hotSpotY
        self.pointsWide = pointsWide
        self.pointsHigh = pointsHigh
        self.representations = representations
    }

    public init(dictionary: [String: Any]) throws {
        guard let frameCount = (dictionary["FrameCount"] as? NSNumber)?.intValue,
              let frameDuration = (dictionary["FrameDuration"] as? NSNumber)?.doubleValue,
              let hotSpotX = (dictionary["HotSpotX"] as? NSNumber)?.doubleValue,
              let hotSpotY = (dictionary["HotSpotY"] as? NSNumber)?.doubleValue,
              let pointsWide = (dictionary["PointsWide"] as? NSNumber)?.doubleValue,
              let pointsHigh = (dictionary["PointsHigh"] as? NSNumber)?.doubleValue,
              let representations = dictionary["Representations"] as? [Data] else {
            throw ImportError.invalidCape("Cape cursor is missing required frame fields")
        }
        self.init(frameCount: frameCount, frameDuration: frameDuration, hotSpotX: hotSpotX, hotSpotY: hotSpotY, pointsWide: pointsWide, pointsHigh: pointsHigh, representations: representations)
    }

    public func dictionary() -> [String: Any] {
        [
            "FrameCount": frameCount,
            "FrameDuration": frameDuration,
            "HotSpotX": hotSpotX,
            "HotSpotY": hotSpotY,
            "PointsWide": pointsWide,
            "PointsHigh": pointsHigh,
            "Representations": representations
        ]
    }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `swift test --filter CapeDocumentTests`

Expected: PASS.

- [ ] **Step 5: Inspect diff checkpoint**

Run: `git diff -- Sources/YumouseCore/Cape/CapeDocument.swift Tests/YumouseCoreTests/CapeDocumentTests.swift`

Expected: only cape model and tests changed.

---

### Task 2: Add Explicit Mousecape Cursor Identifier Mapping

**Files:**
- Create: `Sources/YumouseCore/Cape/CapeCursorIdentifierMapper.swift`
- Test: `Tests/YumouseCoreTests/CapeConversionTests.swift`

- [ ] **Step 1: Write failing mapper tests**

Create `Tests/YumouseCoreTests/CapeConversionTests.swift`:

```swift
import XCTest
@testable import YumouseCore

final class CapeConversionTests: XCTestCase {
    func testWindowsRolesMapToExplicitMousecapeIdentifiersByPriority() {
        XCTAssertEqual(CapeCursorIdentifierMapper.identifier(forWindowsRole: "Arrow"), "com.apple.coregraphics.Arrow")
        XCTAssertEqual(CapeCursorIdentifierMapper.identifier(forWindowsRole: "Normal"), "com.apple.coregraphics.Arrow")
        XCTAssertEqual(CapeCursorIdentifierMapper.identifier(forWindowsRole: "IBeam"), "com.apple.coregraphics.IBeam")
        XCTAssertEqual(CapeCursorIdentifierMapper.identifier(forWindowsRole: "Text"), "com.apple.coregraphics.IBeam")
        XCTAssertEqual(CapeCursorIdentifierMapper.identifier(forWindowsRole: "Wait"), "com.apple.coregraphics.Wait")
        XCTAssertEqual(CapeCursorIdentifierMapper.identifier(forWindowsRole: "Busy"), "com.apple.coregraphics.Wait")
        XCTAssertEqual(CapeCursorIdentifierMapper.identifier(forWindowsRole: "Hand"), "com.apple.cursor.2")
        XCTAssertEqual(CapeCursorIdentifierMapper.identifier(forWindowsRole: "Link"), "com.apple.cursor.2")
        XCTAssertEqual(CapeCursorIdentifierMapper.identifier(forWindowsRole: "Crosshair"), "com.apple.cursor.7")
        XCTAssertEqual(CapeCursorIdentifierMapper.identifier(forWindowsRole: "Move"), "com.apple.cursor.12")
        XCTAssertEqual(CapeCursorIdentifierMapper.identifier(forWindowsRole: "SizeWE"), "com.apple.cursor.19")
        XCTAssertEqual(CapeCursorIdentifierMapper.identifier(forWindowsRole: "SizeNS"), "com.apple.cursor.23")
    }

    func testPriorityPreventsAliasesFromReplacingPrimaryIdentifiers() {
        XCTAssertTrue(CapeCursorIdentifierMapper.priority(forWindowsRole: "Arrow") < CapeCursorIdentifierMapper.priority(forWindowsRole: "UpArrow"))
        XCTAssertTrue(CapeCursorIdentifierMapper.priority(forWindowsRole: "Hand") < CapeCursorIdentifierMapper.priority(forWindowsRole: "Help"))
        XCTAssertTrue(CapeCursorIdentifierMapper.priority(forWindowsRole: "Wait") < CapeCursorIdentifierMapper.priority(forWindowsRole: "AppStarting"))
    }
}
```

- [ ] **Step 2: Run mapper tests to verify failure**

Run: `swift test --filter CapeConversionTests`

Expected: FAIL because `CapeCursorIdentifierMapper` does not exist.

- [ ] **Step 3: Implement explicit mapping**

Create `Sources/YumouseCore/Cape/CapeCursorIdentifierMapper.swift`:

```swift
import Foundation

public enum CapeCursorIdentifierMapper {
    public static func identifier(forWindowsRole role: String) -> String? {
        let normalized = normalize(role)
        return mapping[normalized]
    }

    public static func priority(forWindowsRole role: String) -> Int {
        let normalized = normalize(role)
        return priorityOrder.firstIndex(of: normalized) ?? Int.max
    }

    private static func normalize(_ role: String) -> String {
        role.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private static let mapping: [String: String] = [
        "arrow": "com.apple.coregraphics.Arrow",
        "normal": "com.apple.coregraphics.Arrow",
        "normal select": "com.apple.coregraphics.Arrow",
        "uparrow": "com.apple.coregraphics.Arrow",
        "alternate": "com.apple.coregraphics.Arrow",
        "ibeam": "com.apple.coregraphics.IBeam",
        "text": "com.apple.coregraphics.IBeam",
        "text select": "com.apple.coregraphics.IBeam",
        "wait": "com.apple.coregraphics.Wait",
        "busy": "com.apple.coregraphics.Wait",
        "appstarting": "com.apple.coregraphics.Wait",
        "working": "com.apple.coregraphics.Wait",
        "working in background": "com.apple.coregraphics.Wait",
        "hand": "com.apple.cursor.2",
        "link": "com.apple.cursor.2",
        "link select": "com.apple.cursor.2",
        "help": "com.apple.cursor.40",
        "crosshair": "com.apple.cursor.7",
        "precision": "com.apple.cursor.7",
        "precision select": "com.apple.cursor.7",
        "precisionhair": "com.apple.cursor.7",
        "sizeall": "com.apple.cursor.12",
        "move": "com.apple.cursor.12",
        "sizewe": "com.apple.cursor.19",
        "horizontal": "com.apple.cursor.19",
        "horizontal resize": "com.apple.cursor.19",
        "sizens": "com.apple.cursor.23",
        "vertical": "com.apple.cursor.23",
        "vertical resize": "com.apple.cursor.23",
        "no": "com.apple.cursor.3",
        "unavailable": "com.apple.cursor.3"
    ]

    private static let priorityOrder: [String] = [
        "arrow", "normal", "normal select", "uparrow", "alternate",
        "ibeam", "text", "text select",
        "wait", "busy", "appstarting", "working", "working in background", "no", "unavailable",
        "hand", "link", "link select", "help", "handwriting", "person", "pin",
        "crosshair", "precision", "precision select", "precisionhair",
        "sizeall", "move",
        "sizewe", "horizontal", "horizontal resize",
        "sizens", "vertical", "vertical resize"
    ]
}
```

- [ ] **Step 4: Run mapper tests to verify pass**

Run: `swift test --filter CapeConversionTests`

Expected: PASS.

---

### Task 3: Convert Windows Themes Into Cape Documents

**Files:**
- Create: `Sources/YumouseCore/Cape/CapeDocumentBuilder.swift`
- Modify: `Sources/YumouseCore/Import/WindowsCursorImporter.swift`
- Modify: `Sources/YumouseCore/Import/ImportTypes.swift`
- Test: `Tests/YumouseCoreTests/CapeConversionTests.swift`

- [ ] **Step 1: Extend import result test expectation**

Append to `CapeConversionTests`:

```swift
func testWindowsThemeImportProducesCapeDocumentWithMousecapeIdentifiers() throws {
    let root = FileManager.default.temporaryDirectory
        .appendingPathComponent("CapeWindowsConversionTests")
        .appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    try AniFixture.makeAni(iconData: CurFixture.make32BitCur(width: 2, height: 2, hotspotX: 1, hotspotY: 1), rateJiffies: 6)
        .write(to: root.appendingPathComponent("Normal.ani"))
    try AniFixture.makeAni(iconData: CurFixture.make32BitCur(width: 2, height: 2, hotspotX: 0, hotspotY: 0), rateJiffies: 6)
        .write(to: root.appendingPathComponent("Alternate.ani"))

    let inf = """
    [DefaultInstall]
    AddReg = Wreg
    [Wreg]
    HKCU,"Control Panel\\Cursors",Arrow,0x00020000,"%10%\\%CUR_DIR%\\%pointer%"
    HKCU,"Control Panel\\Cursors",UpArrow,0x00020000,"%10%\\%CUR_DIR%\\%alternate%"
    [Strings]
    CUR_DIR = "Cursors\\Theme"
    pointer = "Normal.ani"
    alternate = "Alternate.ani"
    """
    try inf.write(to: root.appendingPathComponent("install.inf"), atomically: true, encoding: .utf8)

    let result = WindowsCursorImporter().importCursorTheme(at: root, assetRootDirectory: root)

    XCTAssertTrue(result.succeeded)
    let cape = try XCTUnwrap(result.capeDocument)
    let arrow = try XCTUnwrap(cape.cursors["com.apple.coregraphics.Arrow"])
    XCTAssertEqual(arrow.hotSpotX, 1)
    XCTAssertEqual(arrow.hotSpotY, 1)
    XCTAssertEqual(arrow.frameCount, 1)
    XCTAssertEqual(arrow.frameDuration, 0.1, accuracy: 0.0001)
    XCTAssertEqual(arrow.pointsWide, 2)
    XCTAssertEqual(arrow.pointsHigh, 2)
    XCTAssertEqual(arrow.representations.count, 1)
}
```

- [ ] **Step 2: Run test to verify failure**

Run: `swift test --filter CapeConversionTests/testWindowsThemeImportProducesCapeDocumentWithMousecapeIdentifiers`

Expected: FAIL because `ImportResult.capeDocument` does not exist.

- [ ] **Step 3: Add cape document to `ImportResult`**

Modify `Sources/YumouseCore/Import/ImportTypes.swift` so `ImportResult` includes `capeDocument`:

```swift
import Foundation

public struct ImportResult: Equatable, Sendable {
    public var cursorSet: CursorSet?
    public var capeDocument: CapeDocument?
    public var warnings: [ImportWarning]
    public var errors: [ImportError]

    public var succeeded: Bool {
        cursorSet != nil && errors.isEmpty
    }

    public init(cursorSet: CursorSet?, capeDocument: CapeDocument? = nil, warnings: [ImportWarning] = [], errors: [ImportError] = []) {
        self.cursorSet = cursorSet
        self.capeDocument = capeDocument
        self.warnings = warnings
        self.errors = errors
    }
}
```

- [ ] **Step 4: Add cape builder**

Create `Sources/YumouseCore/Cape/CapeDocumentBuilder.swift`:

```swift
import Foundation

public enum CapeDocumentBuilder {
    public static func document(name: String, author: String? = "Yumouse", entries: [(windowsRole: String, frames: [ParsedCursorFrame])]) -> CapeDocument {
        var selectedRoles: [String: String] = [:]
        var cursors: [String: CapeCursor] = [:]

        for entry in entries {
            guard let identifier = CapeCursorIdentifierMapper.identifier(forWindowsRole: entry.windowsRole),
                  let first = entry.frames.first else {
                continue
            }
            if let existingWindowsRole = selectedRoles[identifier],
               CapeCursorIdentifierMapper.priority(forWindowsRole: entry.windowsRole) >= CapeCursorIdentifierMapper.priority(forWindowsRole: existingWindowsRole) {
                continue
            }
            cursors[identifier] = CapeCursor(
                frameCount: entry.frames.count,
                frameDuration: first.duration,
                hotSpotX: first.hotspot.x,
                hotSpotY: first.hotspot.y,
                pointsWide: first.displaySize.width,
                pointsHigh: first.displaySize.height,
                representations: entry.frames.map { $0.pngData }
            )
            selectedRoles[identifier] = entry.windowsRole
        }

        return CapeDocument(name: name, author: author, cursors: cursors)
    }
}
```

- [ ] **Step 5: Modify Windows importer to build cape entries**

In `Sources/YumouseCore/Import/WindowsCursorImporter.swift`, update `importThemeDirectory` to collect parsed entries while it creates preview assets:

```swift
var capeEntries: [(windowsRole: String, frames: [ParsedCursorFrame])] = []
```

Inside the successful parse branch, after `frames` is created and before/after preview asset creation, append:

```swift
capeEntries.append((windowsRole: roleName, frames: frames))
```

When returning the result, build a cape document:

```swift
let capeDocument = CapeDocumentBuilder.document(name: url.lastPathComponent, entries: capeEntries)
return ImportResult(cursorSet: cursorSet, capeDocument: capeDocument, warnings: warnings)
```

- [ ] **Step 6: Run focused conversion test**

Run: `swift test --filter CapeConversionTests/testWindowsThemeImportProducesCapeDocumentWithMousecapeIdentifiers`

Expected: PASS.

- [ ] **Step 7: Run importer tests**

Run: `swift test --filter ImporterFacadeTests`

Expected: PASS.

---

### Task 4: Store Canonical Cape Files Beside Metadata

**Files:**
- Modify: `Sources/YumouseCore/Model/CursorSet.swift`
- Modify: `Sources/YumouseCore/Storage/CursorSetStore.swift`
- Modify: `Sources/YumouseCore/YumouseLibrary.swift`
- Test: `Tests/YumouseCoreTests/CursorSetStoreTests.swift`
- Test: `Tests/YumouseCoreTests/YumouseLibraryTests.swift`

- [ ] **Step 1: Write failing store test**

Add to `CursorSetStoreTests`:

```swift
func testSaveWritesCanonicalCapeDocumentWhenPresent() throws {
    let root = FileManager.default.temporaryDirectory
        .appendingPathComponent("YumouseCapeStoreTests")
        .appendingPathComponent(UUID().uuidString)
    let store = CursorSetStore(rootDirectory: root)
    let cursorSet = CursorSet(name: "Cape", source: .yumouse, cursors: [:], capePath: "cape.plist")
    let cape = CapeDocument(name: "Cape", cursors: [:])

    try store.save(cursorSet, capeDocument: cape)

    let directory = root.appendingPathComponent("CursorSets").appendingPathComponent(cursorSet.id.uuidString)
    XCTAssertTrue(FileManager.default.fileExists(atPath: directory.appendingPathComponent("metadata.json").path))
    XCTAssertTrue(FileManager.default.fileExists(atPath: directory.appendingPathComponent("cape.plist").path))
}
```

- [ ] **Step 2: Run test to verify failure**

Run: `swift test --filter CursorSetStoreTests/testSaveWritesCanonicalCapeDocumentWhenPresent`

Expected: FAIL because `CursorSet.capePath` and `save(_:capeDocument:)` do not exist.

- [ ] **Step 3: Add `capePath` to cursor set**

Modify `Sources/YumouseCore/Model/CursorSet.swift`:

```swift
public struct CursorSet: Codable, Identifiable, Equatable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var author: String?
    public var source: CursorSetSource
    public var cursors: [SystemCursorRole: CursorAsset]
    public var capePath: String?

    public init(
        id: UUID = UUID(),
        name: String,
        author: String? = nil,
        source: CursorSetSource,
        cursors: [SystemCursorRole: CursorAsset],
        capePath: String? = nil
    ) {
        self.id = id
        self.name = name
        self.author = author
        self.source = source
        self.cursors = cursors
        self.capePath = capePath
    }
}
```

- [ ] **Step 4: Add store save overload and cape URL helper**

Modify `Sources/YumouseCore/Storage/CursorSetStore.swift`:

```swift
public func save(_ cursorSet: CursorSet, capeDocument: CapeDocument? = nil) throws {
    let directory = directoryURL(for: cursorSet.id)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    if let capeDocument {
        try capeDocument.propertyListData().write(to: directory.appendingPathComponent(cursorSet.capePath ?? "cape.plist"), options: .atomic)
    }
    let data = try JSONEncoder.yumouse.encode(cursorSet)
    try data.write(to: directory.appendingPathComponent("metadata.json"), options: .atomic)
}

public func capeURL(for cursorSet: CursorSet) -> URL? {
    guard let capePath = cursorSet.capePath else { return nil }
    return directoryURL(for: cursorSet.id).appendingPathComponent(capePath)
}
```

Keep the existing `save(_ cursorSet: CursorSet)` call sites working by using the default `capeDocument: nil` parameter.

- [ ] **Step 5: Store cape on import**

Modify `YumouseLibrary.importWindowsCursorTheme`:

```swift
if var cursorSet = result.cursorSet, result.errors.isEmpty {
    if result.capeDocument != nil {
        cursorSet.capePath = "cape.plist"
    }
    try store.save(cursorSet, capeDocument: result.capeDocument)
}
```

Apply the same pattern in `importCape` after Task 5 creates `capeDocument` for imported cape files.

- [ ] **Step 6: Run storage tests**

Run: `swift test --filter CursorSetStoreTests`

Expected: PASS.

---

### Task 5: Treat Imported `.cape` As Canonical Data

**Files:**
- Modify: `Sources/YumouseCore/Import/CapeImporter.swift`
- Modify: `Sources/YumouseCore/YumouseLibrary.swift`
- Test: `Tests/YumouseCoreTests/ImporterFacadeTests.swift`

- [ ] **Step 1: Write failing cape preservation test**

Add to `ImporterFacadeTests`:

```swift
func testCapeImporterPreservesCapeDocumentForApply() throws {
    let root = FileManager.default.temporaryDirectory
        .appendingPathComponent("CapePreservationTests")
        .appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    let capeURL = root.appendingPathComponent("Example.cape")
    let document = CapeDocument(
        name: "Example Cape",
        author: "Tester",
        cursors: [
            "com.apple.cursor.40": CapeCursor(
                frameCount: 1,
                frameDuration: 0.2,
                hotSpotX: 0,
                hotSpotY: 0,
                pointsWide: 2,
                pointsHigh: 2,
                representations: [try Self.makePNG(width: 2, height: 2)]
            )
        ]
    )
    try document.propertyListData().write(to: capeURL)

    let result = CapeImporter().importCape(at: capeURL, assetRootDirectory: root)

    XCTAssertTrue(result.succeeded)
    XCTAssertEqual(result.capeDocument?.cursors.keys.sorted(), ["com.apple.cursor.40"])
}
```

- [ ] **Step 2: Run test to verify failure**

Run: `swift test --filter ImporterFacadeTests/testCapeImporterPreservesCapeDocumentForApply`

Expected: FAIL because `CapeImporter` does not return `capeDocument`.

- [ ] **Step 3: Parse cape document in `CapeImporter`**

Modify `CapeImporter.importCape` near the plist read:

```swift
let data = try Data(contentsOf: url)
let capeDocument = try CapeDocument(propertyListData: data)
guard let dictionary = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else {
    return ImportResult(cursorSet: nil, errors: [.invalidCape("Unable to read cape plist")])
}
```

Return the cape document:

```swift
return ImportResult(cursorSet: cursorSet, capeDocument: capeDocument, warnings: decoded.warnings)
```

Set `capePath` when creating `CursorSet`:

```swift
let cursorSet = CursorSet(id: id, name: name, author: author, source: .cape(originalPath: url.path), cursors: decoded.cursors, capePath: "cape.plist")
```

- [ ] **Step 4: Update `YumouseLibrary.importCape` to save cape document**

Modify importCape in `Sources/YumouseCore/YumouseLibrary.swift`:

```swift
if let cursorSet = result.cursorSet, result.errors.isEmpty {
    try store.save(cursorSet, capeDocument: result.capeDocument)
}
```

- [ ] **Step 5: Run importer tests**

Run: `swift test --filter ImporterFacadeTests`

Expected: PASS.

---

### Task 6: Apply Stored Cape Through Helper

**Files:**
- Modify: `Sources/YumouseCore/Helper/HelperClient.swift`
- Modify: `Sources/YumouseCore/YumouseLibrary.swift`
- Modify: `Sources/YumouseHelper/main.swift`
- Test: `Tests/YumouseCoreTests/HelperClientTests.swift`
- Test: `Tests/YumouseCoreTests/YumouseLibraryTests.swift`
- Test: `Tests/YumouseCoreTests/HelperSourceTests.swift`

- [ ] **Step 1: Write failing helper client test**

Modify `HelperClientTests` to expect cape-path apply:

```swift
func testMockHelperClientRecordsCapeApplyPath() async throws {
    let helper = MockHelperClient()
    let capeURL = URL(fileURLWithPath: "/tmp/example.cape")

    try await helper.applyCape(at: capeURL)

    let events = await helper.events
    XCTAssertEqual(events, [.applyCape(capeURL.path)])
}
```

- [ ] **Step 2: Run helper client test to verify failure**

Run: `swift test --filter HelperClientTests/testMockHelperClientRecordsCapeApplyPath`

Expected: FAIL because `applyCape(at:)` does not exist.

- [ ] **Step 3: Update helper client API**

Modify `Sources/YumouseCore/Helper/HelperClient.swift`:

```swift
public protocol HelperClient: Sendable {
    func applyCape(at url: URL) async throws
    func restoreDefaults() async throws
}

public func applyCape(at url: URL) async throws {
    try run(command: "apply-cape", arguments: [url.path])
}
```

Update mock:

```swift
public enum Event: Equatable, Sendable {
    case applyCape(String)
    case restore
}

public func applyCape(at url: URL) async throws {
    events.append(.applyCape(url.path))
}
```

Remove or deprecate `apply(_ payload:)` only after all call sites are updated.

- [ ] **Step 4: Update library apply to use stored cape URL**

Modify `YumouseLibrary.apply`:

```swift
public func apply(_ cursorSet: CursorSet) async throws {
    guard let capeURL = store.capeURL(for: cursorSet) else {
        throw ImportError.invalidCape("Cursor set does not include a canonical cape file")
    }
    try await helperClient.applyCape(at: capeURL)
}
```

- [ ] **Step 5: Update helper executable command**

Modify command switch in `Sources/YumouseHelper/main.swift`:

```swift
case "apply-cape":
    guard arguments.count >= 2 else { throw HelperRuntimeError.missingPayloadPath }
    let capeURL = URL(fileURLWithPath: arguments[1])
    let data = try Data(contentsOf: capeURL)
    let cape = try CapeDocument(propertyListData: data)
    try apply(cape)
    print("Applied \(cape.name)")
```

Replace `private func apply(_ payload: HelperPayload) throws` with:

```swift
private func apply(_ cape: CapeDocument) throws {
    guard !cape.cursors.isEmpty else { throw HelperRuntimeError.noCursors }
    let restoreCode = YumouseCGSRestoreDefaults()
    guard restoreCode == 0 else { throw HelperRuntimeError.cgsRestoreFailed(code: restoreCode) }

    for (identifier, cursor) in cape.cursors {
        guard !cursor.representations.isEmpty else { continue }
        guard cursor.frameCount >= 1, cursor.frameCount <= 24 else {
            throw HelperRuntimeError.frameCountOutOfRange(.arrow, cursor.frameCount)
        }
        let images = try cursor.representations.map { data -> CGImage in
            guard let image = NSImage(data: data),
                  let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
                throw HelperRuntimeError.invalidFrame(URL(fileURLWithPath: identifier))
            }
            return cgImage
        }
        let imageArray = images as CFArray
        let code = identifier.withCString { pointer in
            YumouseCGSApplyCursor(
                pointer,
                cursor.pointsWide,
                cursor.pointsHigh,
                cursor.hotSpotX,
                cursor.hotSpotY,
                UInt(images.count),
                cursor.frameDuration,
                imageArray
            )
        }
        guard code == 0 else { throw HelperRuntimeError.cgsApplyFailed(identifier: identifier, code: code) }
    }
}
```

- [ ] **Step 6: Run helper and library tests**

Run: `swift test --filter HelperClientTests && swift test --filter YumouseLibraryTests && swift test --filter HelperSourceTests`

Expected: PASS.

---

### Task 7: Add Cape Export For Converted Themes

**Files:**
- Modify: `Sources/YumouseCore/YumouseLibrary.swift`
- Modify: `Sources/YumouseApp/ContentView.swift`
- Test: `Tests/YumouseCoreTests/YumouseLibraryTests.swift`

- [ ] **Step 1: Write failing export test**

Add to `YumouseLibraryTests`:

```swift
func testExportCapeCopiesStoredCapeFile() throws {
    let root = FileManager.default.temporaryDirectory
        .appendingPathComponent("YumouseExportCapeTests")
        .appendingPathComponent(UUID().uuidString)
    let store = CursorSetStore(rootDirectory: root)
    let helper = MockHelperClient()
    let library = YumouseLibrary(store: store, helperClient: helper)
    let cursorSet = CursorSet(name: "Export", source: .yumouse, cursors: [:], capePath: "cape.plist")
    let cape = CapeDocument(name: "Export", cursors: [:])
    try store.save(cursorSet, capeDocument: cape)
    let destination = root.appendingPathComponent("Export.cape")

    try library.exportCape(cursorSet, to: destination)

    let exported = try CapeDocument(propertyListData: Data(contentsOf: destination))
    XCTAssertEqual(exported.name, "Export")
}
```

- [ ] **Step 2: Run export test to verify failure**

Run: `swift test --filter YumouseLibraryTests/testExportCapeCopiesStoredCapeFile`

Expected: FAIL because `exportCape` does not exist.

- [ ] **Step 3: Implement library export**

Add to `YumouseLibrary`:

```swift
public func exportCape(_ cursorSet: CursorSet, to destination: URL) throws {
    guard let capeURL = store.capeURL(for: cursorSet) else {
        throw ImportError.invalidCape("Cursor set does not include a canonical cape file")
    }
    if FileManager.default.fileExists(atPath: destination.path) {
        try FileManager.default.removeItem(at: destination)
    }
    try FileManager.default.copyItem(at: capeURL, to: destination)
}
```

- [ ] **Step 4: Add UI export action**

In `ContentView`, add a small export button beside apply/delete for selected cursor sets. Use `NSSavePanel` with allowed type `cape`, then call `library.exportCape` through the view model.

Implement in `LibraryViewModel`:

```swift
func exportCape(_ cursorSet: CursorSet, to destination: URL) {
    do {
        try library.exportCape(cursorSet, to: destination)
        message = "已导出 Cape：\(destination.lastPathComponent)"
    } catch {
        message = error.localizedDescription
    }
}
```

Implement button action in the card:

```swift
Button("导出 Cape") {
    let panel = NSSavePanel()
    panel.allowedContentTypes = [.init(filenameExtension: "cape")!]
    panel.nameFieldStringValue = "\(cursorSet.name).cape"
    if panel.runModal() == .OK, let url = panel.url {
        viewModel.exportCape(cursorSet, to: url)
    }
}
```

- [ ] **Step 5: Run export and build tests**

Run: `swift test --filter YumouseLibraryTests/testExportCapeCopiesStoredCapeFile && swift build`

Expected: PASS and build succeeds.

---

### Task 8: Final Verification And Package

**Files:**
- Verify all changed source and test files.
- Package: `scripts/package-app.sh`

- [ ] **Step 1: Run full tests**

Run: `swift test`

Expected: all tests pass with 0 failures.

- [ ] **Step 2: Run release build**

Run: `swift build -c release`

Expected: build completes without compiler errors.

- [ ] **Step 3: Package next dist version**

Before packaging, inspect the current highest `dist/Yumouse_0.3.x.app` and choose the next version. If current highest is `0.3.8` build `11`, run:

```bash
bash scripts/package-app.sh 0.3.9 12
```

Expected: script prints `dist/Yumouse_0.3.9.app`.

- [ ] **Step 4: Verify package signature**

Run: `codesign --verify --deep --strict "dist/Yumouse_0.3.9.app"`

Expected: exit code 0 and no error output.

- [ ] **Step 5: Manual verification**

Use the packaged app:

1. Import `/Users/yuxi/Downloads/守岸人`.
2. Export it as `.cape`.
3. Re-import the exported `.cape`.
4. Apply the re-imported cape.
5. Verify ordinary arrow, text cursor, link hand, busy cursor, and resize cursors do not appear as unrelated roles.

- [ ] **Step 6: Inspect final diff**

Run: `git status --short && git diff --stat`

Expected: only intended code, tests, spec, and plan files changed. Do not commit unless the user explicitly asks.

---

## Self-Review Notes

- Spec coverage: The plan covers cape model, Windows-to-cape conversion, cape import preservation, storage, cape apply, cape export, tests, and packaging.
- No placeholders: The plan contains concrete file paths, commands, and representative code for every implementation task.
- Type consistency: `CapeDocument`, `CapeCursor`, `capeDocument`, `capePath`, `applyCape(at:)`, `capeURL(for:)`, and `exportCape(_:to:)` are introduced before later tasks use them.
- Scope: The plan keeps the current UI and preview model, and replaces only the unstable compatibility/apply boundary.
