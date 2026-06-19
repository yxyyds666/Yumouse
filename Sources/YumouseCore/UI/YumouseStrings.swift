import Foundation

public enum YumouseLanguage: String, CaseIterable, Codable, Sendable {
    case chinese = "zh"
    case english = "en"

    public var displayName: String {
        switch self {
        case .chinese: "中文"
        case .english: "English"
        }
    }
}

/// Bilingual UI strings. Construct with a language and read localized values;
/// switching `language` at the call site re-renders SwiftUI views.
public struct YumouseStrings: Sendable {
    public let language: YumouseLanguage

    public init(_ language: YumouseLanguage) {
        self.language = language
    }

    private func pick(_ zh: String, _ en: String) -> String {
        language == .chinese ? zh : en
    }

    public var appTagline: String { pick("转换、导入并管理你的鼠标样式", "Convert, import and manage your cursor styles") }
    public var sidebarTitle: String { pick("鼠标样式", "Cursor Styles") }
    public var searchPlaceholder: String { pick("搜索", "Search") }
    public var importButton: String { pick("导入", "Import") }
    public var convertWindowsButton: String { pick("转换 Windows 样式", "Convert Windows") }
    public var reloadButton: String { pick("刷新", "Reload") }
    public var applyButton: String { pick("应用", "Apply") }
    public var restoreButton: String { pick("恢复默认", "Restore Defaults") }
    public var exportButton: String { pick("导出 .cape", "Export .cape") }
    public var deleteButton: String { pick("删除", "Delete") }
    public var cancelButton: String { pick("取消", "Cancel") }
    public var restoredDefaults: String { pick("已恢复默认鼠标", "Restored default cursors") }
    public var emptyTitle: String { pick("导入一个鼠标样式开始使用", "Import a cursor style to get started") }
    public var emptySubtitle: String { pick("Yumouse 支持 .cape、.cur、.ani 和 Windows .inf 鼠标主题。", "Yumouse supports .cape, .cur, .ani and Windows .inf cursor themes.") }
    public var detailEmptyTitle: String { pick("选择一个鼠标样式", "Select a cursor style") }
    public var deleteConfirmationTitle: String { pick("删除鼠标样式？", "Delete cursor style?") }
    public var deleteConfirmationMessage: String { pick("这会从 Yumouse 存储中移除已导入的鼠标样式。", "This removes the imported cursor style from Yumouse storage.") }
    public var languageLabel: String { pick("语言", "Language") }
    private var partialParserSuffix: String { pick("解析支持仍为部分实现", "parser support is still partial") }

    public func applied(_ name: String) -> String { pick("已应用 \(name)", "Applied \(name)") }
    public func appliedWithoutArrow(_ name: String) -> String {
        pick("已应用 \(name)，但此样式不包含普通箭头；只有包含的鼠标角色会变化。",
             "Applied \(name), but it has no arrow cursor; only the included roles change.")
    }
    public func deleted(_ name: String) -> String { pick("已删除 \(name)", "Deleted \(name)") }
    public func imported(_ name: String) -> String { pick("已导入 \(name)", "Imported \(name)") }
    public func importedWithWarnings(_ name: String, warningCount: Int) -> String {
        pick("已导入 \(name)，有 \(warningCount) 个警告；\(partialParserSuffix)",
             "Imported \(name) with \(warningCount) warnings; \(partialParserSuffix)")
    }
    public func importFailed(errorCount: Int) -> String { pick("导入失败：\(errorCount) 个错误", "Import failed: \(errorCount) errors") }
    public func cursorRoleCount(_ count: Int) -> String { pick("\(count) 个鼠标角色", "\(count) cursor roles") }
    public func importedCount(_ count: Int) -> String { pick("\(count) 个样式", "\(count) styles") }
    public func exported(_ name: String) -> String { pick("已导出 \(name)", "Exported \(name)") }
}
