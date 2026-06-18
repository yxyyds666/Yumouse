import XCTest
@testable import YumouseCore

final class CapeDocumentTests: XCTestCase {
    func testCapeDocumentWritesMousecapeFieldNames() throws {
        let imageData = Data([0x89, 0x50, 0x4E, 0x47])
        let document = CapeDocument(
            name: "Converted Theme",
            author: "Yumouse",
            cursors: [
                "com.apple.coregraphics.Arrow": CapeCursor(
                    frameCount: 1,
                    frameDuration: 0.2,
                    hotSpotX: 1,
                    hotSpotY: 2,
                    pointsWide: 32,
                    pointsHigh: 32,
                    representations: [imageData]
                )
            ]
        )

        let data = try document.propertyListData()
        let plist = try XCTUnwrap(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        XCTAssertEqual(plist["CapeName"] as? String, "Converted Theme")
        XCTAssertEqual(plist["Author"] as? String, "Yumouse")
        let cursors = try XCTUnwrap(plist["Cursors"] as? [String: Any])
        let arrow = try XCTUnwrap(cursors["com.apple.coregraphics.Arrow"] as? [String: Any])
        XCTAssertEqual((arrow["FrameCount"] as? NSNumber)?.intValue, 1)
        XCTAssertEqual((arrow["FrameDuration"] as? NSNumber)?.doubleValue, 0.2)
        XCTAssertEqual((arrow["HotSpotX"] as? NSNumber)?.doubleValue, 1)
        XCTAssertEqual((arrow["HotSpotY"] as? NSNumber)?.doubleValue, 2)
        XCTAssertEqual((arrow["PointsWide"] as? NSNumber)?.doubleValue, 32)
        XCTAssertEqual((arrow["PointsHigh"] as? NSNumber)?.doubleValue, 32)
        XCTAssertEqual(arrow["Representations"] as? [Data], [imageData])
    }

    func testCapeDocumentReadsMousecapeFieldNames() throws {
        let plist: [String: Any] = [
            "CapeName": "Imported Cape",
            "Author": "Mousecape",
            "Cursors": [
                "com.apple.coregraphics.Arrow": [
                    "FrameCount": 1,
                    "FrameDuration": 0.1,
                    "HotSpotX": 3,
                    "HotSpotY": 4,
                    "PointsWide": 32,
                    "PointsHigh": 32,
                    "Representations": [Data([1, 2, 3])]
                ]
            ]
        ]
        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)

        let document = try CapeDocument(propertyListData: data)

        XCTAssertEqual(document.name, "Imported Cape")
        XCTAssertEqual(document.author, "Mousecape")
        XCTAssertEqual(document.cursors["com.apple.coregraphics.Arrow"]?.hotSpotX, 3)
    }
}
