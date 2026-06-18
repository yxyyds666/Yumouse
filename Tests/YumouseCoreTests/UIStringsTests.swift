import XCTest
@testable import YumouseCore

final class UIStringsTests: XCTestCase {
    func testPrimaryUIStringsAreChinese() {
        XCTAssertEqual(YumouseUIStrings.cursorSetsSection, "鼠标样式")
        XCTAssertEqual(YumouseUIStrings.importButton, "导入")
        XCTAssertEqual(YumouseUIStrings.reloadButton, "刷新")
        XCTAssertEqual(YumouseUIStrings.applyButton, "应用")
        XCTAssertEqual(YumouseUIStrings.restoreButton, "恢复默认")
        XCTAssertEqual(YumouseUIStrings.restoredDefaults, "已恢复默认鼠标")
        XCTAssertEqual(YumouseUIStrings.deleteButton, "删除")
        XCTAssertEqual(YumouseUIStrings.emptyTitle, "导入一个鼠标样式开始使用")
        XCTAssertEqual(YumouseUIStrings.deleteConfirmationTitle, "删除鼠标样式？")
        XCTAssertEqual(YumouseUIStrings.convertWindowsButton, "转换 Windows 样式为 macOS")
        XCTAssertEqual(YumouseUIStrings.heroSubtitle, "转换、导入并管理你的鼠标样式")
        XCTAssertEqual(YumouseUIStrings.importedSectionTitle, "已导入的鼠标样式")
    }

    func testDynamicMessagesAreChinese() {
        XCTAssertEqual(YumouseUIStrings.applied("示例"), "已应用 示例")
        XCTAssertEqual(YumouseUIStrings.deleted("示例"), "已删除 示例")
        XCTAssertEqual(YumouseUIStrings.imported("示例"), "已导入 示例")
        XCTAssertEqual(YumouseUIStrings.appliedWithoutArrow("示例"), "已应用 示例，但此样式不包含普通箭头；只有包含的鼠标角色会变化。")
        XCTAssertEqual(YumouseUIStrings.importFailed(errorCount: 2), "导入失败：2 个错误")
    }
}
