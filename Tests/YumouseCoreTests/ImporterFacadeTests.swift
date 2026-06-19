import XCTest
import AppKit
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

    func testCapeImporterDecodesArrowCursorAsset() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("CapeImporterTests")
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let capeURL = root.appendingPathComponent("Example.cape")
        let imageData = try Self.makePNG(width: 2, height: 2)
        let cape: NSDictionary = [
            "CapeName": "Example Cape",
            "Author": "Tester",
            "Version": 2.0,
            "Cursors": [
                "com.apple.coregraphics.Arrow": [
                    "FrameCount": 1,
                    "FrameDuration": 0.2,
                    "HotSpotX": 1,
                    "HotSpotY": 1,
                    "PointsWide": 2,
                    "PointsHigh": 2,
                    "Representations": [imageData]
                ]
            ]
        ]
        cape.write(to: capeURL, atomically: true)

        let result = CapeImporter().importCape(at: capeURL, assetRootDirectory: root)

        XCTAssertTrue(result.succeeded)
        XCTAssertEqual(result.warnings, [])
        XCTAssertEqual(result.cursorSet?.name, "Example Cape")
        XCTAssertEqual(result.cursorSet?.author, "Tester")
        let asset = result.cursorSet?.cursors[.arrow]
        XCTAssertEqual(asset?.hotspot, CodablePoint(x: 1, y: 1))
        XCTAssertEqual(asset?.displaySize, CodableSize(width: 2, height: 2))
        XCTAssertEqual(asset?.frames, [CursorFrame(imagePath: "frames/arrow-0.png", duration: 0.2)])
        XCTAssertTrue(FileManager.default.fileExists(atPath: root.appendingPathComponent(result.cursorSet!.id.uuidString).appendingPathComponent("frames/arrow-0.png").path))
    }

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

    func testWindowsImporterChoosesMostCompleteInfWhenDirectoryContainsBrokenInf() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("WindowsImporterInfSelectionTests")
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let normalURL = root.appendingPathComponent("Normal.ani")
        let linkURL = root.appendingPathComponent("Link.ani")
        let iconData = CurFixture.make32BitCur(width: 2, height: 2, hotspotX: 1, hotspotY: 1)
        try AniFixture.makeAni(iconData: iconData, rateJiffies: 6).write(to: normalURL)
        try AniFixture.makeAni(iconData: iconData, rateJiffies: 6).write(to: linkURL)

        let brokenInf = """
        [DefaultInstall]
        AddReg = Wreg
        [Wreg]
        HKCU,"Control Panel\\Cursors",Arrow,0x00020000,"%10%\\%CUR_DIR%\\%pointer%"
        HKCU,"Control Panel\\Cursors",Hand,0x00020000,"%10%\\%CUR_DIR%\\%link%"
        [Strings]
        CUR_DIR = "Cursors\\Broken"
        """
        let completeInf = """
        [DefaultInstall]
        AddReg = Wreg
        [Wreg]
        HKCU,"Control Panel\\Cursors",Arrow,0x00020000,"%10%\\%CUR_DIR%\\%pointer%"
        HKCU,"Control Panel\\Cursors",Hand,0x00020000,"%10%\\%CUR_DIR%\\%link%"
        [Strings]
        CUR_DIR = "Cursors\\Theme"
        pointer = "Normal.ani"
        link = "Link.ani"
        """
        try brokenInf.write(to: root.appendingPathComponent("0-broken.inf"), atomically: true, encoding: .utf8)
        try completeInf.write(to: root.appendingPathComponent("z-complete.inf"), atomically: true, encoding: .utf8)

        let result = WindowsCursorImporter().importCursorTheme(at: root, assetRootDirectory: root)

        XCTAssertTrue(result.succeeded)
        XCTAssertNotNil(result.cursorSet?.cursors[.arrow])
        XCTAssertNotNil(result.cursorSet?.cursors[.pointingHand])
    }

    func testWindowsImporterUsesCommonCursorFilenamesWhenInfIsMissing() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("WindowsImporterFilenameFallbackTests")
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let iconData = CurFixture.make32BitCur(width: 2, height: 2, hotspotX: 1, hotspotY: 1)
        try AniFixture.makeAni(iconData: iconData, rateJiffies: 6).write(to: root.appendingPathComponent("Normal.ani"))
        try AniFixture.makeAni(iconData: iconData, rateJiffies: 6).write(to: root.appendingPathComponent("Link.ani"))

        let result = WindowsCursorImporter().importCursorTheme(at: root, assetRootDirectory: root)

        XCTAssertTrue(result.succeeded)
        XCTAssertNotNil(result.cursorSet?.cursors[.arrow])
        XCTAssertNotNil(result.cursorSet?.cursors[.pointingHand])
    }

    func testWindowsImporterUsesFilenameFallbackToFillRolesMissingFromPartialInf() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("WindowsImporterPartialInfFallbackTests")
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let iconData = CurFixture.make32BitCur(width: 2, height: 2, hotspotX: 1, hotspotY: 1)
        for filename in ["Normal.ani", "Link.ani", "Horizontal.ani", "Vertical.ani"] {
            try AniFixture.makeAni(iconData: iconData, rateJiffies: 6).write(to: root.appendingPathComponent(filename))
        }

        let partialInf = """
        [DefaultInstall]
        AddReg = Wreg
        [Wreg]
        HKCU,"Control Panel\\Cursors",Arrow,0x00020000,"%10%\\%CUR_DIR%\\%pointer%"
        HKCU,"Control Panel\\Cursors",Hand,0x00020000,"%10%\\%CUR_DIR%\\%link%"
        [Strings]
        CUR_DIR = "Cursors\\Theme"
        pointer = "Normal.ani"
        link = "Link.ani"
        """
        try partialInf.write(to: root.appendingPathComponent("install.inf"), atomically: true, encoding: .utf8)

        let result = WindowsCursorImporter().importCursorTheme(at: root, assetRootDirectory: root)

        XCTAssertTrue(result.succeeded)
        XCTAssertNotNil(result.cursorSet?.cursors[.arrow])
        XCTAssertNotNil(result.cursorSet?.cursors[.pointingHand])
        XCTAssertNotNil(result.cursorSet?.cursors[.resizeLeftRight])
        XCTAssertNotNil(result.cursorSet?.cursors[.resizeUpDown])
    }

    func testWindowsImporterKeepsPrimaryRoleWhenInfContainsAliasesForSameSystemRole() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("WindowsImporterRolePriorityTests")
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try AniFixture.makeAni(iconData: CurFixture.make32BitCur(width: 2, height: 2, hotspotX: 1, hotspotY: 1, bgra: [0x00, 0x00, 0xFF, 0xFF]), rateJiffies: 6)
            .write(to: root.appendingPathComponent("Normal.ani"))
        try AniFixture.makeAni(iconData: CurFixture.make32BitCur(width: 2, height: 2, hotspotX: 0, hotspotY: 0, bgra: [0xFF, 0x00, 0x00, 0xFF]), rateJiffies: 6)
            .write(to: root.appendingPathComponent("Alternate.ani"))
        try AniFixture.makeAni(iconData: CurFixture.make32BitCur(width: 2, height: 2, hotspotX: 1, hotspotY: 0), rateJiffies: 6)
            .write(to: root.appendingPathComponent("Link.ani"))
        try AniFixture.makeAni(iconData: CurFixture.make32BitCur(width: 2, height: 2, hotspotX: 0, hotspotY: 1), rateJiffies: 6)
            .write(to: root.appendingPathComponent("Help.ani"))

        let inf = """
        [DefaultInstall]
        AddReg = Wreg
        [Wreg]
        HKCU,"Control Panel\\Cursors",Arrow,0x00020000,"%10%\\%CUR_DIR%\\%pointer%"
        HKCU,"Control Panel\\Cursors",UpArrow,0x00020000,"%10%\\%CUR_DIR%\\%alternate%"
        HKCU,"Control Panel\\Cursors",Hand,0x00020000,"%10%\\%CUR_DIR%\\%link%"
        HKCU,"Control Panel\\Cursors",Help,0x00020000,"%10%\\%CUR_DIR%\\%help%"
        [Strings]
        CUR_DIR = "Cursors\\Theme"
        pointer = "Normal.ani"
        alternate = "Alternate.ani"
        link = "Link.ani"
        help = "Help.ani"
        """
        try inf.write(to: root.appendingPathComponent("install.inf"), atomically: true, encoding: .utf8)

        let result = WindowsCursorImporter().importCursorTheme(at: root, assetRootDirectory: root)

        XCTAssertTrue(result.succeeded)
        XCTAssertEqual(result.cursorSet?.cursors[.arrow]?.hotspot, CodablePoint(x: 1, y: 1))
        XCTAssertEqual(result.cursorSet?.cursors[.pointingHand]?.hotspot, CodablePoint(x: 1, y: 0))
        let arrowFramePath = result.cursorSet!.cursors[.arrow]!.frames[0].imagePath
        let arrowFrameURL = root.appendingPathComponent(result.cursorSet!.id.uuidString).appendingPathComponent(arrowFramePath)
        let arrowImage = NSBitmapImageRep(data: try Data(contentsOf: arrowFrameURL))!
        let color = arrowImage.colorAt(x: 0, y: 0)!.usingColorSpace(.deviceRGB)!
        XCTAssertGreaterThan(color.redComponent, 0.9)
        XCTAssertLessThan(color.blueComponent, 0.1)
    }

    private static func makePNG(width: Int, height: Int) throws -> Data {
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: width,
            pixelsHigh: height,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: width * 4,
            bitsPerPixel: 32
        ), let pixels = rep.bitmapData else {
            throw NSError(domain: "YumouseTests", code: 1)
        }
        for index in stride(from: 0, to: width * height * 4, by: 4) {
            pixels[index + 0] = 255
            pixels[index + 1] = 0
            pixels[index + 2] = 0
            pixels[index + 3] = 255
        }
        guard let data = rep.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "YumouseTests", code: 2)
        }
        return data
    }
}
