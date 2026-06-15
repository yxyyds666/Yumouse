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
