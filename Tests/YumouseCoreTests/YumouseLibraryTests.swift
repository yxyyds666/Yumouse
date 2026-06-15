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

    func testImportCurStoresArrowCursorAsset() throws {
        let root = temporaryDirectory()
        let curURL = root.appendingPathComponent("Arrow.cur")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try CurFixture.make32BitCur(width: 2, height: 2, hotspotX: 1, hotspotY: 1).write(to: curURL)

        let library = YumouseLibrary(store: CursorSetStore(rootDirectory: root), helperClient: MockHelperClient())
        let result = try library.importWindowsCursorTheme(at: curURL)

        XCTAssertTrue(result.succeeded)
        let stored = try library.listCursorSets().first
        XCTAssertEqual(stored?.cursors[.arrow]?.frames.count, 1)
    }

    func testApplyUsesHelperClient() async throws {
        let root = temporaryDirectory()
        let helper = MockHelperClient()
        let library = YumouseLibrary(store: CursorSetStore(rootDirectory: root), helperClient: helper)
        let cursorSet = CursorSet(name: "Apply Me", source: .yumouse, cursors: [:])
        try library.save(cursorSet)

        try await library.apply(cursorSet)

        let events = await helper.events
        XCTAssertEqual(events, [.apply("Apply Me")])
    }

    func testDeleteRemovesSavedCursorSet() throws {
        let root = temporaryDirectory()
        let library = YumouseLibrary(store: CursorSetStore(rootDirectory: root), helperClient: MockHelperClient())
        let cursorSet = CursorSet(name: "Remove Me", source: .yumouse, cursors: [:])
        try library.save(cursorSet)

        try library.delete(cursorSet)

        XCTAssertTrue(try library.listCursorSets().isEmpty)
    }

    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("YumouseLibraryTests")
            .appendingPathComponent(UUID().uuidString)
    }
}
