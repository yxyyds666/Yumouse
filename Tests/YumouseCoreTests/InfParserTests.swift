import XCTest
@testable import YumouseCore

final class InfParserTests: XCTestCase {
    func testParsesRegistryCursorMappings() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let infURL = root.appendingPathComponent("theme.inf")
        try """
        [DefaultInstall]
        AddReg = Scheme.Reg

        [Scheme.Reg]
        HKCU,"Control Panel\\Cursors",Arrow,0x00020000,"Normal.cur"
        HKCU,"Control Panel\\Cursors",Hand,0x00020000,"Link.cur"
        """.write(to: infURL, atomically: true, encoding: .utf8)

        let mappings = try InfCursorThemeParser.cursorRoleToFilenameMap(infURL: infURL)

        XCTAssertEqual(mappings["arrow"], "Normal.cur")
        XCTAssertEqual(mappings["hand"], "Link.cur")
    }
}
