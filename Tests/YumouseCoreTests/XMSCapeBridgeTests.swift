import XCTest
import AppKit
@testable import YumouseCore

final class XMSCapeBridgeTests: XCTestCase {
    /// Solid-color PNG of the given pixel size.
    private static func makePNG(width: Int, height: Int, gray: CGFloat) -> Data {
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: width * 4, bitsPerPixel: 32
        )!
        let img = NSImage(size: NSSize(width: width, height: height))
        img.addRepresentation(rep)
        img.lockFocus()
        NSColor(white: gray, alpha: 1).setFill()
        NSRect(x: 0, y: 0, width: width, height: height).fill()
        img.unlockFocus()
        return rep.representation(using: .png, properties: [:])!
    }

    private static func pngSize(_ data: Data) -> (w: Int, h: Int)? {
        guard let rep = NSBitmapImageRep(data: data) else { return nil }
        return (rep.pixelsWide, rep.pixelsHigh)
    }

    // MARK: cape -> xms

    func testCapeToXMSSlicesFramesAndInfersScales() throws {
        // Arrow: PointsWide 32, two reps — 1x (32x64 = 2 frames) and 2x (64x128 = 2 frames)
        let cape = CapeDocument(
            name: "T", author: "A", version: 2.0,
            cursors: [
                "com.apple.coregraphics.Arrow": CapeCursor(
                    frameCount: 2, frameDuration: 0.1,
                    hotSpotX: 1, hotSpotY: 2, pointsWide: 32, pointsHigh: 32,
                    representations: [
                        Self.makePNG(width: 32, height: 64, gray: 0.3),
                        Self.makePNG(width: 64, height: 128, gray: 0.6)
                    ]
                )
            ]
        )

        let xms = try XMSCapeBridge.xmsDocument(from: cape)
        let arrow = try XCTUnwrap(xms.cursors["com.apple.coregraphics.Arrow"])
        XCTAssertEqual(arrow.hotSpot, CodablePoint(x: 1, y: 2))
        XCTAssertEqual(arrow.displaySize, CodableSize(width: 32, height: 32))
        XCTAssertEqual(arrow.frames.count, 2)
        XCTAssertEqual(arrow.frames[0].duration, 0.1, accuracy: 1e-9)
        // each frame carries both scales
        XCTAssertEqual(Set(arrow.frames[0].scales.keys), ["1x", "2x"])
        // 1x frame is 32x32, 2x frame is 64x64
        XCTAssertEqual(Self.pngSize(arrow.frames[0].scales["1x"]!)?.w, 32)
        XCTAssertEqual(Self.pngSize(arrow.frames[0].scales["1x"]!)?.h, 32)
        XCTAssertEqual(Self.pngSize(arrow.frames[0].scales["2x"]!)?.w, 64)
        XCTAssertEqual(Self.pngSize(arrow.frames[0].scales["2x"]!)?.h, 64)
    }

    // MARK: xms -> cape

    func testXMSToCapeStacksFramesPerScale() throws {
        let xms = XMSDocument(
            name: "T", author: "A", capeVersion: 2.0,
            cursors: [
                "com.apple.cursor.2": XMSCursor(
                    hotSpot: CodablePoint(x: 3, y: 4),
                    displaySize: CodableSize(width: 32, height: 32),
                    frames: [
                        XMSFrame(duration: 0.2, scales: ["1x": Self.makePNG(width: 32, height: 32, gray: 0.2)]),
                        XMSFrame(duration: 0.5, scales: ["1x": Self.makePNG(width: 32, height: 32, gray: 0.8)])
                    ]
                )
            ]
        )

        let cape = try XMSCapeBridge.capeDocument(from: xms)
        let cursor = try XCTUnwrap(cape.cursors["com.apple.cursor.2"])
        XCTAssertEqual(cursor.frameCount, 2)
        // per-frame durations degrade to the first frame's duration
        XCTAssertEqual(cursor.frameDuration, 0.2, accuracy: 1e-9)
        XCTAssertEqual(cursor.hotSpotX, 3)
        XCTAssertEqual(cursor.pointsWide, 32)
        XCTAssertEqual(cursor.representations.count, 1)
        // stacked image is 32 wide x (32*2) tall
        XCTAssertEqual(Self.pngSize(cursor.representations[0])?.w, 32)
        XCTAssertEqual(Self.pngSize(cursor.representations[0])?.h, 64)
    }

    // MARK: round trip

    func testCapeRoundTripPreservesFrameGeometry() throws {
        let cape = CapeDocument(
            name: "RT", author: "A", version: 2.0,
            cursors: [
                "com.apple.coregraphics.Wait": CapeCursor(
                    frameCount: 4, frameDuration: 0.05,
                    hotSpotX: 5, hotSpotY: 6, pointsWide: 24, pointsHigh: 24,
                    representations: [Self.makePNG(width: 24, height: 96, gray: 0.4)]
                )
            ]
        )

        let back = try XMSCapeBridge.capeDocument(from: XMSCapeBridge.xmsDocument(from: cape))
        let cursor = try XCTUnwrap(back.cursors["com.apple.coregraphics.Wait"])
        XCTAssertEqual(cursor.frameCount, 4)
        XCTAssertEqual(cursor.frameDuration, 0.05, accuracy: 1e-9)
        XCTAssertEqual(cursor.hotSpotX, 5)
        XCTAssertEqual(cursor.hotSpotY, 6)
        XCTAssertEqual(cursor.pointsWide, 24)
        XCTAssertEqual(Self.pngSize(cursor.representations[0])?.w, 24)
        XCTAssertEqual(Self.pngSize(cursor.representations[0])?.h, 96)
    }
}
