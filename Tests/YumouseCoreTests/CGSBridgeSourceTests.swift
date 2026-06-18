import XCTest

/// Source-level regression guards that the CGS bridge keeps the signature and
/// alias mechanism verified against the working Mousecape fork
/// (/Users/yuxi/vscode源码/Mousecape), which overrides the arrow on macOS 26.
final class CGSBridgeSourceTests: XCTestCase {
    private func bridgeSource() throws -> String {
        let packageRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let bridgeURL = packageRoot.appendingPathComponent("Sources/YumouseCGSBridge/YumouseCGSBridge.m")
        return try String(contentsOf: bridgeURL, encoding: .utf8)
    }

    func testUsesTwelveArgumentSignatureWithBoundsAndRepeatCount() throws {
        let source = try bridgeSource()
        // Working-fork order: frameCount, imageArray, size, hotspot, seed,
        // bounds, frameDuration, repeatCount.
        XCTAssertTrue(source.contains("NSUInteger frameCount,\n    CFArrayRef imageArray,\n    CGSize cursorSize,\n    CGPoint hotspot,\n    int *seed,\n    CGRect bounds,\n    CGFloat frameDuration,\n    NSInteger repeatCount"))
        // bounds uses the hotspot origin (matching the working fork), not 0,0.
        XCTAssertTrue(source.contains("CGRectMake(hotspot.x, hotspot.y, size.width, size.height)"))
    }

    func testProvidesArrowIBeamAliasFanout() throws {
        let source = try bridgeSource()
        XCTAssertTrue(source.contains("YumouseCGSCursorAliasesForIdentifier"))
        XCTAssertTrue(source.contains("CGSCursorNameForSystemCursor"))
        XCTAssertTrue(source.contains("rangeOfString:@\"arrow\""))
        XCTAssertTrue(source.contains("rangeOfString:@\"ibeam\""))
    }

    func testProvidesPrepareAndRestore() throws {
        let source = try bridgeSource()
        XCTAssertTrue(source.contains("int YumouseCGSPrepareForApply(void)"))
        XCTAssertTrue(source.contains("int YumouseCGSRestoreDefaults(void)"))
        XCTAssertTrue(source.contains("CoreCursorUnregisterAll"))
    }
}
