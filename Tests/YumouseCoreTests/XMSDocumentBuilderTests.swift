import XCTest
import AppKit
@testable import YumouseCore

final class XMSDocumentBuilderTests: XCTestCase {
    private static func makePNG(width: Int, height: Int) -> Data {
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: width * 4, bitsPerPixel: 32
        )!
        return rep.representation(using: .png, properties: [:])!
    }

    private static func frame(px: Int, duration: TimeInterval) -> ParsedCursorFrame {
        ParsedCursorFrame(
            pngData: makePNG(width: px, height: px),
            hotspot: CodablePoint(x: 1, y: 1),
            displaySize: CodableSize(width: Double(px), height: Double(px)),
            duration: duration
        )
    }

    func testBuildsIdentifierKeyedCursorsWithPerFrameDurations() throws {
        let xms = XMSDocumentBuilder.document(name: "Theme", entries: [
            (windowsRole: "Normal", frames: [Self.frame(px: 32, duration: 0.1), Self.frame(px: 32, duration: 0.3)])
        ])

        let arrow = try XCTUnwrap(xms.cursors["com.apple.coregraphics.Arrow"])
        XCTAssertEqual(arrow.frames.count, 2)
        XCTAssertEqual(arrow.frames[0].duration, 0.1, accuracy: 1e-9)
        XCTAssertEqual(arrow.frames[1].duration, 0.3, accuracy: 1e-9)
        XCTAssertEqual(arrow.frames[0].scales.keys.first, "1x")
    }

    func testAliasDoesNotOverwritePrimaryRole() throws {
        let xms = XMSDocumentBuilder.document(name: "Theme", entries: [
            (windowsRole: "Arrow", frames: [Self.frame(px: 32, duration: 0.1)]),
            (windowsRole: "UpArrow", frames: [Self.frame(px: 32, duration: 0.9)])
        ])
        // Arrow (primary) wins over UpArrow (alias) for com.apple.coregraphics.Arrow
        let arrow = try XCTUnwrap(xms.cursors["com.apple.coregraphics.Arrow"])
        XCTAssertEqual(arrow.frames[0].duration, 0.1, accuracy: 1e-9)
    }

    func testLargeCursorNormalizedToPointsWithScaleLabel() throws {
        // Mirrors CapeDocumentBuilder: assets >64px normalize to 32pt; the
        // scale label is pixelWidth/32. A 96px cursor -> 32pt, labelled 3x.
        let xms = XMSDocumentBuilder.document(name: "Theme", entries: [
            (windowsRole: "Normal", frames: [Self.frame(px: 96, duration: 0.1)])
        ])
        let arrow = try XCTUnwrap(xms.cursors["com.apple.coregraphics.Arrow"])
        XCTAssertEqual(arrow.displaySize, CodableSize(width: 32, height: 32))
        XCTAssertEqual(arrow.frames[0].scales.keys.first, "3x")
    }
}
