import XCTest
@testable import YumouseCore

final class XMSDocumentTests: XCTestCase {
    private func tempDir() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("XMSDocumentTests")
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    /// A tiny but valid 1x1 PNG so round-trips exercise real image bytes.
    private static func makePNG(byte: UInt8) -> Data {
        // Not a real PNG decode target here; XMSDocument stores raw frame bytes
        // verbatim, so any non-empty payload round-trips identically.
        Data([0x89, 0x50, 0x4E, 0x47, byte])
    }

    private func sampleDocument() -> XMSDocument {
        XMSDocument(
            name: "Sample",
            author: "Tester",
            capeVersion: 2.0,
            cursors: [
                "com.apple.coregraphics.Arrow": XMSCursor(
                    hotSpot: CodablePoint(x: 1, y: 2),
                    displaySize: CodableSize(width: 32, height: 32),
                    frames: [
                        XMSFrame(duration: 0.1, scales: [
                            "1x": Self.makePNG(byte: 1),
                            "2x": Self.makePNG(byte: 2)
                        ]),
                        XMSFrame(duration: 0.2, scales: [
                            "1x": Self.makePNG(byte: 3),
                            "2x": Self.makePNG(byte: 4)
                        ])
                    ]
                ),
                "com.apple.cursor.2": XMSCursor(
                    hotSpot: CodablePoint(x: 0, y: 0),
                    displaySize: CodableSize(width: 24, height: 24),
                    frames: [
                        XMSFrame(duration: 1.0, scales: ["1x": Self.makePNG(byte: 9)])
                    ]
                )
            ]
        )
    }

    func testBundleRoundTripPreservesEverything() throws {
        let root = try tempDir()
        let bundleURL = root.appendingPathComponent("Sample.xms")
        let original = sampleDocument()

        try original.write(to: bundleURL)
        let loaded = try XMSDocument(contentsOf: bundleURL)

        XCTAssertEqual(loaded, original)
    }

    func testBundleLayoutWritesManifestAndPerScaleFrames() throws {
        let root = try tempDir()
        let bundleURL = root.appendingPathComponent("Layout.xms")
        try sampleDocument().write(to: bundleURL)

        let fm = FileManager.default
        XCTAssertTrue(fm.fileExists(atPath: bundleURL.appendingPathComponent("manifest.json").path))
        // cursors/<identifier>/<scale>/<frameIndex>.png
        let arrow1x0 = bundleURL
            .appendingPathComponent("cursors/com.apple.coregraphics.Arrow/1x/0.png")
        let arrow2x1 = bundleURL
            .appendingPathComponent("cursors/com.apple.coregraphics.Arrow/2x/1.png")
        XCTAssertTrue(fm.fileExists(atPath: arrow1x0.path))
        XCTAssertTrue(fm.fileExists(atPath: arrow2x1.path))
    }

    func testManifestDoesNotEmbedImageBytes() throws {
        let root = try tempDir()
        let bundleURL = root.appendingPathComponent("NoEmbed.xms")
        try sampleDocument().write(to: bundleURL)

        let manifestData = try Data(contentsOf: bundleURL.appendingPathComponent("manifest.json"))
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: manifestData) as? [String: Any])
        XCTAssertEqual(json["name"] as? String, "Sample")
        XCTAssertEqual(json["author"] as? String, "Tester")
        let cursors = try XCTUnwrap(json["cursors"] as? [String: Any])
        let arrow = try XCTUnwrap(cursors["com.apple.coregraphics.Arrow"] as? [String: Any])
        let frames = try XCTUnwrap(arrow["frames"] as? [[String: Any]])
        XCTAssertEqual(frames.count, 2)
        // scales map to relative filenames, not embedded data
        let scales = try XCTUnwrap(frames[0]["scales"] as? [String: Any])
        XCTAssertEqual(scales["1x"] as? String, "0.png")
    }
}
