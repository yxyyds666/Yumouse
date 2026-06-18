import XCTest
import AppKit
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

    func testCapeDocumentBuilderNormalizesLargeWindowsCursorFramesToMacCursorPoints() throws {
        let frames = try CurParser.frames(from: CurFixture.make32BitCur(width: 160, height: 160, hotspotX: 22, hotspotY: 27))

        let document = CapeDocumentBuilder.document(name: "HighRes", entries: [(windowsRole: "Arrow", frames: frames)])

        let arrow = try XCTUnwrap(document.cursors["com.apple.coregraphics.Arrow"])
        XCTAssertEqual(arrow.pointsWide, 32)
        XCTAssertEqual(arrow.pointsHigh, 32)
        XCTAssertEqual(arrow.hotSpotX, 4.4, accuracy: 0.0001)
        XCTAssertEqual(arrow.hotSpotY, 5.4, accuracy: 0.0001)
    }

    func testCapeDocumentBuilderPacksAnimatedWindowsFramesIntoSingleRepresentationStrip() throws {
        let first = try CurParser.frames(from: CurFixture.make32BitCur(width: 2, height: 2, hotspotX: 1, hotspotY: 1)).first!
        let second = try CurParser.frames(from: CurFixture.make32BitCur(width: 2, height: 2, hotspotX: 1, hotspotY: 1, bgra: [0xFF, 0x00, 0x00, 0xFF])).first!

        let document = CapeDocumentBuilder.document(name: "Animated", entries: [(windowsRole: "Arrow", frames: [first, second])])

        let arrow = try XCTUnwrap(document.cursors["com.apple.coregraphics.Arrow"])
        XCTAssertEqual(arrow.frameCount, 2)
        XCTAssertEqual(arrow.representations.count, 1)
        let strip = try XCTUnwrap(NSBitmapImageRep(data: arrow.representations[0]))
        XCTAssertEqual(strip.pixelsWide, 2)
        XCTAssertEqual(strip.pixelsHigh, 4)
        let header = Array(arrow.representations[0].prefix(2))
        XCTAssertTrue(header == [0x49, 0x49] || header == [0x4D, 0x4D])
    }
}
