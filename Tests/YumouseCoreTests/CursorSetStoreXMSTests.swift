import XCTest
@testable import YumouseCore

final class CursorSetStoreXMSTests: XCTestCase {
    private func tempDir() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("YumouseStoreXMSTests")
            .appendingPathComponent(UUID().uuidString)
    }

    func testSaveWritesXMSBundleAndExposesURL() throws {
        let root = tempDir()
        let store = CursorSetStore(rootDirectory: root)
        let cursorSet = CursorSet(name: "XMS", source: .yumouse, cursors: [:], xmsPath: "style.xms")
        let xms = XMSDocument(name: "XMS", cursors: [:])

        try store.save(cursorSet, xmsDocument: xms)

        let url = try XCTUnwrap(store.xmsURL(for: cursorSet))
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.appendingPathComponent("manifest.json").path))
        // round-trips back
        let loaded = try XMSDocument(contentsOf: url)
        XCTAssertEqual(loaded.name, "XMS")
    }

    func testXMSURLNilWhenNoXMSPath() {
        let root = tempDir()
        let store = CursorSetStore(rootDirectory: root)
        let cursorSet = CursorSet(name: "NoXMS", source: .yumouse, cursors: [:])
        XCTAssertNil(store.xmsURL(for: cursorSet))
    }
}
