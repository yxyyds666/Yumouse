import XCTest
import AppKit
@testable import YumouseCore

final class ImporterXMSOutputTests: XCTestCase {
    private func tempDir() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("ImporterXMSOutputTests")
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private static func makePNG(width: Int, height: Int) -> Data {
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: width * 4, bitsPerPixel: 32
        )!
        return rep.representation(using: .png, properties: [:])!
    }

    func testCapeImportProducesXMSDocument() throws {
        let root = try tempDir()
        let capeURL = root.appendingPathComponent("Example.cape")
        let cape = CapeDocument(
            name: "Example", author: "Tester", version: 2.0,
            cursors: [
                "com.apple.cursor.40": CapeCursor(
                    frameCount: 1, frameDuration: 0.2,
                    hotSpotX: 0, hotSpotY: 0, pointsWide: 32, pointsHigh: 32,
                    representations: [Self.makePNG(width: 32, height: 32)]
                )
            ]
        )
        try cape.propertyListData().write(to: capeURL)

        let result = CapeImporter().importCape(at: capeURL, assetRootDirectory: root)

        XCTAssertTrue(result.succeeded)
        let xms = try XCTUnwrap(result.xmsDocument)
        XCTAssertEqual(xms.cursors.keys.sorted(), ["com.apple.cursor.40"])
        XCTAssertEqual(xms.cursors["com.apple.cursor.40"]?.frames.count, 1)
    }
}
