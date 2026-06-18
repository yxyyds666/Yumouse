import XCTest

final class CGSBridgeSourceTests: XCTestCase {
    func testRegisterCursorUsesMousecapeCompatibleArgumentShape() throws {
        let testFile = URL(fileURLWithPath: #filePath)
        let packageRoot = testFile
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let bridgeURL = packageRoot.appendingPathComponent("Sources/YumouseCGSBridge/YumouseCGSBridge.m")
        let source = try String(contentsOf: bridgeURL, encoding: .utf8)

        XCTAssertTrue(source.contains("NSUInteger frameCount,\n    CFArrayRef imageArray,\n    CGSize cursorSize,\n    CGPoint hotspot,\n    int *seed,\n    CGRect bounds"))
        XCTAssertTrue(source.contains("CGFloat frameDuration,\n    NSInteger repeatCount"))
        XCTAssertTrue(source.contains("frameCount,\n        images,\n        size,\n        hotspot"))
        XCTAssertTrue(source.contains("&seed,\n        CGRectMake"))
        XCTAssertTrue(source.contains("CGSCursorNameForSystemCursor"))
        XCTAssertTrue(source.contains("rangeOfString:@\"arrow\""))
        XCTAssertTrue(source.contains("rangeOfString:@\"ibeam\""))
    }
}
