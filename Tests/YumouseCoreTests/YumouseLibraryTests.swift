import AppKit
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

    func testImportCapeStoresDecodedFrameAssets() throws {
        let root = temporaryDirectory()
        let capeURL = root.appendingPathComponent("Decoded.cape")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let cape: NSDictionary = [
            "CapeName": "Decoded Cape",
            "Version": 2.0,
            "Cursors": [
                "com.apple.coregraphics.Arrow": [
                    "FrameCount": 1,
                    "FrameDuration": 0.1,
                    "HotSpotX": 0,
                    "HotSpotY": 0,
                    "PointsWide": 2,
                    "PointsHigh": 2,
                    "Representations": [try Self.makePNG(width: 2, height: 2)]
                ]
            ]
        ]
        cape.write(to: capeURL, atomically: true)

        let library = YumouseLibrary(store: CursorSetStore(rootDirectory: root), helperClient: MockHelperClient())
        let result = try library.importCape(at: capeURL)

        XCTAssertTrue(result.succeeded)
        let stored = try XCTUnwrap(try library.listCursorSets().first)
        let frame = try XCTUnwrap(stored.cursors[.arrow]?.frames.first)
        XCTAssertTrue(FileManager.default.fileExists(atPath: library.frameURL(for: stored, frame: frame).path))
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

    func testFrameURLResolvesRelativeFramePathInsideStoredCursorSetDirectory() {
        let root = temporaryDirectory()
        let library = YumouseLibrary(store: CursorSetStore(rootDirectory: root), helperClient: MockHelperClient())
        let cursorSet = CursorSet(name: "Preview", source: .yumouse, cursors: [:])
        let frame = CursorFrame(imagePath: "frames/arrow-0.png", duration: 1.0)

        let url = library.frameURL(for: cursorSet, frame: frame)

        XCTAssertEqual(url.path, root.appendingPathComponent("CursorSets").appendingPathComponent(cursorSet.id.uuidString).appendingPathComponent("frames/arrow-0.png").path)
    }

    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("YumouseLibraryTests")
            .appendingPathComponent(UUID().uuidString)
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
            pixels[index + 0] = 0
            pixels[index + 1] = 0
            pixels[index + 2] = 255
            pixels[index + 3] = 255
        }
        guard let data = rep.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "YumouseTests", code: 2)
        }
        return data
    }
}
