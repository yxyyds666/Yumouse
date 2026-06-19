import XCTest
@testable import YumouseCore

final class YumouseLibraryXMSApplyTests: XCTestCase {
    private func tempDir() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("YumouseLibraryXMSApplyTests")
            .appendingPathComponent(UUID().uuidString)
    }

    func testApplyPrefersXMSBundle() async throws {
        let root = tempDir()
        let store = CursorSetStore(rootDirectory: root)
        let helper = MockHelperClient()
        let library = YumouseLibrary(store: store, helperClient: helper)

        let cursorSet = CursorSet(name: "X", source: .yumouse, cursors: [:], xmsPath: "style.xms")
        try store.save(cursorSet, xmsDocument: XMSDocument(name: "X", cursors: [:]))

        try await library.apply(cursorSet)

        let events = await helper.events
        XCTAssertEqual(events.count, 1)
        if case let .applyXMS(path) = events[0] {
            XCTAssertTrue(path.hasSuffix("style.xms"))
        } else {
            XCTFail("expected applyXMS event, got \(events)")
        }
    }

    func testApplyFallsBackToCapeWhenNoXMS() async throws {
        let root = tempDir()
        let store = CursorSetStore(rootDirectory: root)
        let helper = MockHelperClient()
        let library = YumouseLibrary(store: store, helperClient: helper)

        let cursorSet = CursorSet(name: "C", source: .yumouse, cursors: [:], capePath: "cape.plist")
        try store.save(cursorSet, capeDocument: CapeDocument(name: "C", cursors: [:]))

        try await library.apply(cursorSet)

        let events = await helper.events
        if case .applyCape = events.first {} else {
            XCTFail("expected applyCape fallback, got \(events)")
        }
    }
}
