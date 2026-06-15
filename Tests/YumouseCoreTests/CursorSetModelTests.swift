import XCTest
@testable import YumouseCore

final class CursorSetModelTests: XCTestCase {
    func testCursorSetRoundTripsThroughJSON() throws {
        let cursorSet = CursorSet(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
            name: "Shorekeeper",
            author: "Example Author",
            source: .windowsTheme(originalPath: "/tmp/theme"),
            cursors: [
                .arrow: CursorAsset(
                    role: .arrow,
                    hotspot: CodablePoint(x: 4, y: 5),
                    displaySize: CodableSize(width: 32, height: 32),
                    frames: [CursorFrame(imagePath: "frames/arrow-0.png", duration: 0.1)]
                )
            ]
        )

        let data = try JSONEncoder.yumouse.encode(cursorSet)
        let decoded = try JSONDecoder.yumouse.decode(CursorSet.self, from: data)

        XCTAssertEqual(decoded.id, cursorSet.id)
        XCTAssertEqual(decoded.name, "Shorekeeper")
        XCTAssertEqual(decoded.cursors[.arrow]?.hotspot.x, 4)
        XCTAssertEqual(decoded.cursors[.arrow]?.frames.first?.duration, 0.1)
    }

    func testSystemCursorRoleRawValuesStayStable() {
        XCTAssertEqual(SystemCursorRole.arrow.rawValue, "arrow")
        XCTAssertEqual(SystemCursorRole.iBeam.rawValue, "ibeam")
        XCTAssertEqual(SystemCursorRole.pointingHand.rawValue, "pointingHand")
    }
}
