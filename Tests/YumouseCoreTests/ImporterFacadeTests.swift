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

    func testWindowsImporterConvertsCurFileToArrowAsset() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("WindowsImporterTests")
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let curURL = root.appendingPathComponent("Arrow.cur")
        try CurFixture.make32BitCur(width: 2, height: 2, hotspotX: 1, hotspotY: 1).write(to: curURL)

        let result = WindowsCursorImporter().importCursorTheme(at: curURL, assetRootDirectory: root)

        XCTAssertTrue(result.succeeded)
        XCTAssertEqual(result.cursorSet?.name, "Arrow")
        let asset = result.cursorSet?.cursors[.arrow]
        XCTAssertEqual(asset?.hotspot, CodablePoint(x: 1, y: 1))
        XCTAssertEqual(asset?.displaySize, CodableSize(width: 2, height: 2))
        XCTAssertEqual(asset?.frames.count, 1)
        XCTAssertTrue(FileManager.default.fileExists(atPath: root.appendingPathComponent(result.cursorSet!.id.uuidString).appendingPathComponent(asset!.frames[0].imagePath).path))
    }
}
