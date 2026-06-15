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
