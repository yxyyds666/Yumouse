import XCTest
@testable import YumouseCore

final class BootstrapTests: XCTestCase {
    func testCoreModuleExposesVersion() {
        XCTAssertEqual(YumouseVersion.current, "0.1.0")
    }
}
