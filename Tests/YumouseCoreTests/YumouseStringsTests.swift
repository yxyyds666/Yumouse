import XCTest
@testable import YumouseCore

final class YumouseStringsTests: XCTestCase {
    func testChineseStrings() {
        let s = YumouseStrings(.chinese)
        XCTAssertEqual(s.applyButton, "应用")
        XCTAssertEqual(s.restoreButton, "恢复默认")
        XCTAssertEqual(s.applied("示例"), "已应用 示例")
        XCTAssertEqual(s.importedCount(3), "3 个样式")
    }

    func testEnglishStrings() {
        let s = YumouseStrings(.english)
        XCTAssertEqual(s.applyButton, "Apply")
        XCTAssertEqual(s.restoreButton, "Restore Defaults")
        XCTAssertEqual(s.applied("Demo"), "Applied Demo")
        XCTAssertEqual(s.importedCount(3), "3 styles")
    }

    func testLanguageDisplayNames() {
        XCTAssertEqual(YumouseLanguage.chinese.displayName, "中文")
        XCTAssertEqual(YumouseLanguage.english.displayName, "English")
        XCTAssertEqual(YumouseLanguage.allCases.count, 2)
    }
}
