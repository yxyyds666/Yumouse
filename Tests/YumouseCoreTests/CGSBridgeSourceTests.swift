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

        XCTAssertTrue(source.contains("NSUInteger frameCount,\n    CFArrayRef imageArray,\n    CGSize cursorSize"))
        XCTAssertTrue(source.contains("CGRect bounds"))
        XCTAssertTrue(source.contains("NSInteger repeatCount"))
        XCTAssertTrue(source.contains("frameCount,\n        images,\n        CGSizeMake(width, height)"))
    }
}
