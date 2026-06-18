public enum YumouseUIStrings {
    public static let cursorSetsSection = "鼠标样式"
    public static let emptyListMessage = "还没有导入鼠标样式"
    public static let importButton = "导入"
    public static let convertWindowsButton = "转换 Windows 样式为 macOS"
    public static let reloadButton = "刷新"
    public static let applyButton = "应用"
    public static let restoreButton = "恢复默认"
    public static let exportButton = "导出"
    public static let deleteButton = "删除"
    public static let cancelButton = "取消"
    public static let restoredDefaults = "已恢复默认鼠标"
    public static let emptyTitle = "导入一个鼠标样式开始使用"
    public static let emptySubtitle = "Yumouse 支持 .cape、.cur、.ani 和 Windows .inf 鼠标主题。"
    public static let heroSubtitle = "转换、导入并管理你的鼠标样式"
    public static let importedSectionTitle = "已导入的鼠标样式"
    public static let deleteConfirmationTitle = "删除鼠标样式？"
    public static let deleteConfirmationMessage = "这会从 Yumouse 存储中移除已导入的鼠标样式。"
    public static let partialParserSuffix = "解析支持仍为部分实现"

    public static func applied(_ name: String) -> String {
        "已应用 \(name)"
    }

    public static func appliedWithoutArrow(_ name: String) -> String {
        "已应用 \(name)，但此样式不包含普通箭头；只有包含的鼠标角色会变化。"
    }

    public static func deleted(_ name: String) -> String {
        "已删除 \(name)"
    }

    public static func imported(_ name: String) -> String {
        "已导入 \(name)"
    }

    public static func importedWithWarnings(_ name: String, warningCount: Int) -> String {
        "已导入 \(name)，有 \(warningCount) 个警告；\(partialParserSuffix)"
    }

    public static func importFailed(errorCount: Int) -> String {
        "导入失败：\(errorCount) 个错误"
    }

    public static func cursorRoleCount(_ count: Int) -> String {
        "\(count) 个鼠标角色"
    }

    public static func importedCount(_ count: Int) -> String {
        "\(count) 个样式"
    }

    public static func exported(_ name: String) -> String {
        "已导出 \(name)"
    }
}
