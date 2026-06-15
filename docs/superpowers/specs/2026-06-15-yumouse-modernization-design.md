# Yumouse Modernization Design / Yumouse 现代化设计

## Summary / 摘要

Yumouse 是一个新的 macOS 26+ 鼠标样式管理器。它不是 Mousecape 代码库的延续，而是一个独立的 Swift/SwiftUI 项目；在必要时，它会参考 Mousecape 的鼠标替换思路和私有 CoreGraphics/CGS API 使用经验。

Yumouse is a new macOS 26+ cursor style manager. It is not a continuation of the Mousecape codebase. It will be developed as an independent Swift/SwiftUI project that references Mousecape's cursor replacement ideas and private CoreGraphics/CGS API usage where needed.

第一版会提供完整窗口 macOS 应用，用于导入、管理、预览、应用和恢复鼠标样式。它支持导入 Mousecape `.cape` 文件，但不会把 `.cape` 作为内部存储格式。

The first version will provide a full-window macOS app for importing, managing, previewing, applying, and restoring cursor styles. It will support importing Mousecape `.cape` files but will not use `.cape` as its internal storage format.

## Decisions / 已确认决策

- 项目路径 / Project path: `/Users/yuxi/vscode源码/Yumouse`
- 仓库 / Repository: 独立 Git 仓库 / independent Git repository
- 应用名称 / App name: `Yumouse`
- 平台 / Platform: 仅 macOS 26 及以上 / macOS 26 and newer only
- 主应用语言 / Main app language: Swift 和 SwiftUI / Swift and SwiftUI
- 核心逻辑语言 / Core logic language: Swift
- Helper 边界 / Helper boundary: 只允许最小 helper 使用 C 或 Objective-C 调用私有 CoreGraphics/CGS API / a minimal helper may use C or Objective-C only for private CoreGraphics/CGS calls
- 第一版功能范围 / First-version scope: 导入、管理、预览、应用和恢复鼠标样式 / import, manage, preview, apply, and restore cursor styles
- `.cape` 兼容 / `.cape` compatibility: 只做导入兼容 / import-only compatibility
- 商业使用 / Commercial use: 不在范围内，因为 Mousecape 许可在复用其代码或实现时限制为个人和非商业用途 / out of scope because Mousecape's license restricts use to personal and non-commercial purposes when its code or implementation is reused

## Goals / 目标

- 用清晰的 Swift 架构构建现代鼠标样式管理器。 / Build a modern cursor manager with a clean Swift architecture.
- 避免继承 Mousecape 的 AppKit 控制器结构和 Objective-C 数据层。 / Avoid carrying over Mousecape's AppKit controller structure and Objective-C data layer.
- 通过严格限定范围的 helper 保留 Mousecape 中有价值的鼠标替换能力。 / Preserve useful cursor replacement behavior from Mousecape through a tightly scoped helper.
- 支持真实世界 Windows 鼠标主题，包括 `.cur`、`.ani` 和 `.inf`。 / Support real-world Windows cursor themes, including `.cur`, `.ani`, and `.inf` imports.
- 保持架构足够清晰，后续可以添加完整编辑器而不需要重写基础。 / Keep the app understandable enough to later add a full cursor editor without rewriting the foundation.

## Non-Goals / 非目标

- 不支持 macOS 26 以下版本。 / Do not support macOS versions below 26.
- 第一版不做纯菜单栏应用。 / Do not provide a menu-bar-only app in the first version.
- 第一版不做完整鼠标编辑器。 / Do not provide a complete cursor editor in the first version.
- 不做 `.cape` 导出，也不保证与 Mousecape 完全双向兼容。 / Do not provide `.cape` export or perfect two-way compatibility with Mousecape.
- 不做商业分发或变现。 / Do not provide commercial distribution or monetization.
- 不把 Mousecape 的 Objective-C UI/控制器作为生产架构复用。 / Do not reuse Mousecape's Objective-C UI/controllers as production architecture.

## Architecture / 架构

Yumouse 分为三层：`YumouseApp`、`YumouseCore` 和 `YumouseHelper`。

Yumouse will be split into three layers: `YumouseApp`, `YumouseCore`, and `YumouseHelper`.

### YumouseApp

主 SwiftUI 应用负责窗口、导航、导入入口、鼠标样式列表、预览区域、应用/恢复操作和用户可见错误。

The main SwiftUI app owns the window, navigation, import entry points, cursor set list, preview surface, apply/restore actions, and user-visible errors.

职责 / Responsibilities:

- 显示鼠标样式集合。 / Display cursor sets.
- 显示当前已应用状态。 / Show current applied cursor set state.
- 启动 `.cape`、`.cur`、`.ani` 和 `.inf` 主题导入。 / Start imports for `.cape`, `.cur`, `.ani`, and `.inf` cursor themes.
- 显示导入 warnings 和 errors。 / Show import warnings and errors.
- 通过 core facade 触发应用和恢复操作。 / Trigger apply and restore operations through the core facade.
- 持久化用户偏好。 / Persist user-facing preferences.

主 App 不直接调用私有 CoreGraphics/CGS API。

The app should not call private CoreGraphics/CGS APIs directly.

### YumouseCore

Swift core 负责数据模型、导入管线、存储、预览准备，以及 App 使用的公开 facade。

The Swift core owns data models, import pipelines, storage, preview preparation, and the public facade used by the app.

职责 / Responsibilities:

- 定义内部 `CursorSet` 模型。 / Define the internal `CursorSet` model.
- 将 `.cape` 导入为内部模型。 / Import `.cape` files into the internal model.
- 将 Windows 鼠标主题导入为内部模型。 / Import Windows cursor themes into the internal model.
- 规范化尺寸、热点、帧和时长。 / Normalize cursor sizes, hotspots, frames, and durations.
- 在 Application Support 中存储 metadata 和图片资源。 / Store metadata and image assets under Application Support.
- 将 `CursorSet` 编译成 helper 可消费的 payload。 / Compile a `CursorSet` into the payload consumed by the helper.
- 提供 typed Swift 接口执行 apply/restore。 / Provide a typed Swift interface for apply/restore operations.

### YumouseHelper

Helper 必须保持很小，只用于隔离私有 API 调用和系统鼠标注册行为。

The helper is intentionally small. It exists to isolate private API calls and system cursor registration behavior.

职责 / Responsibilities:

- 接收 app/core 准备好的 cursor payload。 / Receive a prepared cursor payload from the app/core.
- 必要时把 payload 图片转换成 CGImage。 / Convert payload images into CGImage values when needed.
- 通过私有 CoreGraphics/CGS API 注册鼠标图片。 / Register cursor images through private CoreGraphics/CGS API calls.
- 恢复系统默认鼠标。 / Restore default system cursors.
- 返回结构化成功或失败结果。 / Return structured success or failure results.

Helper 不包含导入逻辑、UI 逻辑或持久化模型所有权。

The helper must not contain import logic, UI logic, or persistent model ownership.

## Data Model / 数据模型

Yumouse 使用新的 Swift `Codable` 模型，而不是把 `.cape` plist 当作内部格式。

Yumouse will use a new Swift `Codable` model instead of treating `.cape` plist files as the internal format.

Initial model shape / 初始模型形态:

```swift
struct CursorSet: Codable, Identifiable {
    var id: UUID
    var name: String
    var author: String?
    var source: CursorSetSource
    var cursors: [SystemCursorRole: CursorAsset]
}

struct CursorAsset: Codable {
    var role: SystemCursorRole
    var hotspot: CodablePoint
    var displaySize: CodableSize
    var frames: [CursorFrame]
}

struct CursorFrame: Codable {
    var imagePath: String
    var duration: TimeInterval
}
```

实现阶段可以调整具体类型名，但模型边界保持不变。

The exact type names may change during implementation, but the model should keep these boundaries.

- Metadata 使用 Codable 数据存储。 / Metadata is stored as Codable data.
- 图片字节作为独立文件存储。 / Image bytes are stored as separate files.
- 鼠标角色使用明确 enum，而不是在整个 app 中使用裸字符串。 / Cursor roles are explicit enum values, not raw stringly typed keys throughout the app.
- 保留导入来源信息，方便调试和未来 UI 展示。 / Imported source information is tracked for debugging and future UI.

## Storage / 存储

Yumouse 会将数据存储在 Application Support 下，例如：

Yumouse will store data under Application Support, for example:

```text
~/Library/Application Support/Yumouse/
  CursorSets/
    <cursor-set-id>/
      metadata.json
      frames/
        <role>-<frame-index>.png
```

这种结构便于迁移、检查和调试。第一版不需要 SQLite。

This layout keeps cursor sets portable, inspectable, and easy to debug. SQLite is not required for the first version.

## Import Pipeline / 导入管线

所有 importer 都输出统一的内部 `CursorSet` 结果，并携带 warnings 和 skipped roles。

All importers produce the same internal `CursorSet` result plus warnings and skipped roles.

### `.cape` Import / `.cape` 导入

`.cape` importer 读取旧 Mousecape plist 结构，提取 metadata 和 representations，将图片写入 Yumouse 存储并创建 `CursorSet`。

The `.cape` importer reads the old Mousecape plist shape, extracts cursor metadata and representations, writes images into Yumouse storage, and creates a `CursorSet`.

兼容性只限导入。Yumouse 不承诺导出 `.cape` 或保留每个 Mousecape 特有 metadata。

Compatibility is import-only. Yumouse does not promise to export `.cape` or preserve every Mousecape-specific metadata detail.

### `.cur` Import / `.cur` 导入

`.cur` importer 解析 ICO/CUR directory entries，解码 BMP-backed cursor frames，读取热点，并创建默认映射到 Arrow 的单 cursor `CursorSet`。

The `.cur` importer parses ICO/CUR directory entries, decodes BMP-backed cursor frames, reads hotspots, and creates a one-cursor `CursorSet` mapped to Arrow by default.

至少支持 32-bit、24-bit、8-bit 调色板、4-bit 调色板和 1-bit 单色 cursor。

Supported bit depths should include at least 32-bit, 24-bit, 8-bit palettized, 4-bit palettized, and 1-bit monochrome cursors.

### `.ani` Import / `.ani` 导入

`.ani` importer 解析 RIFF/ACON chunks，提取 frame rate 数据，解码 embedded icon frames，并保留动画 timing。

The `.ani` importer parses RIFF/ACON chunks, extracts frame rate data, decodes embedded icon frames, and preserves animation timing.

### `.inf` Theme Import / `.inf` 主题导入

`.inf` importer 读取 Windows 鼠标主题映射，解析引用的 `.cur` 和 `.ani` 文件，将 Windows roles 映射到 macOS system cursor roles，并导入为单个 `CursorSet`。

The `.inf` importer reads Windows cursor theme mappings, resolves referenced `.cur` and `.ani` files, maps Windows roles to macOS system cursor roles, and imports all supported files into a single `CursorSet`.

## Apply And Restore Flow / 应用与恢复流程

主 App 不直接调用私有 API。

The main app does not call private APIs directly.

Apply flow / 应用流程:

1. 用户选择 cursor set 并点击 Apply。 / User selects a cursor set and clicks Apply.
2. YumouseCore 校验 cursor set 并编译 helper payload。 / YumouseCore validates the cursor set and compiles a helper payload.
3. YumouseApp 将 payload 发送给 YumouseHelper。 / YumouseApp sends the payload to YumouseHelper.
4. YumouseHelper 通过私有 CGS 调用注册每个 cursor role。 / YumouseHelper registers each cursor role through private CGS calls.
5. helper 成功后，YumouseCore 记录已应用 cursor set ID。 / YumouseCore records the applied cursor set ID only after the helper reports success.
6. YumouseApp 刷新 UI 已应用状态。 / YumouseApp refreshes applied state in the UI.

Restore flow / 恢复流程:

1. 用户点击 Restore。 / User clicks Restore.
2. YumouseApp 请求 YumouseHelper 恢复默认 cursor。 / YumouseApp asks YumouseHelper to restore default cursors.
3. 成功后 YumouseCore 清除已应用 cursor set ID。 / YumouseCore clears the applied cursor set ID after success.
4. YumouseApp 刷新 UI 已应用状态。 / YumouseApp refreshes applied state in the UI.

## UI Scope / UI 范围

第一版使用完整窗口 SwiftUI app。

The first version uses a full-window SwiftUI app.

Initial screens / 初始界面:

- 鼠标样式集合主窗口。 / Main library window with cursor set list.
- `.cape`、`.cur`、`.ani` 和 `.inf` folder 导入入口。 / Import entry area for `.cape`, `.cur`, `.ani`, and `.inf` folders.
- Cursor set 详情和预览面板。 / Cursor set detail/preview panel.
- Apply、Restore、Delete 和 Show in Finder 操作。 / Apply, Restore, Delete, and Show in Finder actions.
- 显示 warnings、skipped roles 和 errors 的导入结果弹窗。 / Import result dialog with warnings, skipped roles, and errors.

Deferred UI / 延后功能:

- 完整 cursor 编辑器。 / Full cursor editor.
- 手动热点编辑。 / Manual hotspot editing.
- 单个 role 图片替换。 / Per-role image replacement.
- 云同步。 / Cloud sync.
- 主题市场。 / Theme marketplace.
- 内置自动更新。 / Built-in automatic updates.

## macOS 26 Strategy / macOS 26 策略

Yumouse 只支持 macOS 26 及以上。它应优先使用当前 API，不为 macOS 11 到 15 提供兼容回退。

Yumouse targets macOS 26 and newer only. It should prefer current APIs without compatibility fallbacks for macOS 11 through 15.

Implications / 影响:

- 可以直接使用 `SMAppService` 管理 helper/login item。 / `SMAppService` can be used directly for helper/login item management.
- SwiftUI 和 AppKit 集成可以假定 macOS 26 行为。 / SwiftUI and AppKit integrations can assume macOS 26 behavior.
- 不需要为旧系统写 `@available` fallback。 / No `@available` fallbacks are needed for older systems.
- 工具链支持时，CI/build settings 应强制 macOS 26 最低部署目标。 / CI/build settings should enforce macOS 26 as the minimum deployment target when tooling supports it.

## License And Attribution / 许可与署名

Mousecape 的许可只允许在保留原始版权声明、条件和免责声明的情况下再分发和修改，并且仅限个人/非商业用途。

Mousecape's license allows redistribution and modification only with the original copyright notice, conditions, and disclaimer retained, and only for personal/non-commercial use.

Yumouse 会保留 `NOTICE.md` 说明 Mousecape 的影响和许可限制。如果复制或高度翻译 Mousecape-derived 代码，相关文件也必须保留适当署名注释。

Yumouse will retain a `NOTICE.md` explaining Mousecape's influence and licensing restrictions. If any Mousecape-derived code is copied or closely translated, the relevant files must also retain appropriate attribution comments.

除非所有 Mousecape-derived 实现都被移除或替换为独立许可实现，否则 Yumouse 不应定位为商业产品。

Yumouse should not be positioned as a commercial product unless all Mousecape-derived implementation is removed or replaced with independently licensed work.

## Risks / 风险

- 私有 CGS API 可能在 macOS 26 或后续小版本中变化。 / Private CGS APIs may change in macOS 26 or later point releases.
- SIP、sandbox、签名和 helper 注册可能限制 apply/restore 行为。 / System Integrity Protection, app sandboxing, signing, and helper registration may constrain apply/restore behavior.
- Windows cursor 文件差异很大，importers 需要真实 fixture 测试。 / Windows cursor files vary widely; importers need real-world fixture testing.
- `.cape` 兼容可能暴露旧 Mousecape 数据边界问题。 / `.cape` compatibility may expose edge cases from older Mousecape data.
- Helper failure modes 必须能在 UI 中可见并可恢复。 / Helper failure modes must be visible and recoverable from the UI.

## Validation Criteria / 验证标准

第一阶段完成条件：

The first implementation phase is complete when:

- Yumouse 可以作为 macOS 26+ SwiftUI app build。 / The Yumouse project builds as a macOS 26+ SwiftUI app.
- 仓库有清晰初始 commits。 / The repository has clear initial commits.
- app 能将 `.cape` 导入到 Yumouse 存储。 / The app can import a `.cape` file into Yumouse storage.
- app 能导入类似 `守岸人` 的 Windows cursor theme folder。 / The app can import a Windows cursor theme folder such as `守岸人`.
- app 能预览 cursor frames 和动画 timing。 / The app can preview cursor frames and animation timing.
- 第一阶段 packaged shell 必须调用真实 helper 边界且不伪造成功；真实 Arrow 应用在后续 CGS 阶段完成。 / The Phase 1 packaged shell must call the real helper boundary and must not fake success; real Arrow application is completed in the follow-up CGS phase.
- 第一阶段 restore 必须调用真实 helper 边界且显示明确失败；真实系统默认 cursor 恢复在后续 CGS 阶段完成。 / Phase 1 restore must call the real helper boundary and show explicit failure; real default system cursor restoration is completed in the follow-up CGS phase.
- app 重启后能持久化并重新读取 cursor sets。 / The app persists cursor sets and reloads them after restart.

## Open Implementation Notes / 实施说明

- Helper 通信方式在设计阶段不固定，可以是直接执行 helper、XPC 或 login item 风格 helper；实施计划应比较这些选项。 / The helper communication transport is intentionally not fixed in this design. It can be direct executable invocation, XPC, or a login item style helper. The implementation plan should compare these options.
- 在明确鼠标替换约束前，第一版应避免 sandbox。 / The first version should avoid sandboxing until cursor replacement constraints are better understood.
- 即使从当前 Mousecape 分支移植行为，importers 也应使用 Swift 编写。 / Importers should be written in Swift even when porting behavior from the current Mousecape branch.
