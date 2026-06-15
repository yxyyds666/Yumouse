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
