# Yumouse

Yumouse 是一个计划中的 macOS 26+ 鼠标样式管理器，主要使用 Swift 和 SwiftUI 开发。

Yumouse is a planned macOS 26+ cursor style manager written primarily in Swift and SwiftUI.

本项目会现代化重写 Mousecape 中验证过的鼠标样式管理思路，同时使用新的应用架构、新的 Swift 数据模型和独立 Git 仓库。

The project will modernize the cursor management ideas explored in Mousecape while using a new app architecture, a new Swift data model, and an independent Git repository.

## 范围 / Scope

- 仅支持 macOS 26+ / macOS 26+ only
- SwiftUI 完整窗口应用 / SwiftUI full-window app
- 使用 Swift Core 负责鼠标样式存储、导入、预览和管理 / Swift core for cursor set storage, import, preview, and management
- 使用最小 helper 层调用私有 CoreGraphics/CGS 鼠标注册 API / Minimal helper layer for private CoreGraphics/CGS cursor registration
- 兼容导入 Mousecape `.cape` 文件 / Import compatibility for Mousecape `.cape` files
- 支持导入 Windows `.cur`、`.ani` 和 `.inf` 鼠标主题 / Import support for Windows `.cur`, `.ani`, and `.inf` cursor themes

## 许可说明 / License Notice

Yumouse 可能会参考 Mousecape 的实现思路，尤其是系统鼠标样式替换机制。Mousecape 原始许可将再分发、使用和修改限制为个人及非商业用途。只要 Yumouse 添加了源自或高度参考 Mousecape 的实现，就会保留适当的版权和许可说明。

Yumouse may reference implementation ideas from Mousecape, especially the system cursor replacement mechanism. Mousecape's original license restricts redistribution, use, and modification to personal and non-commercial purposes. Yumouse will retain appropriate copyright and license notices before any implementation derived from or closely based on Mousecape code is added.

## Phase 1 / 第一阶段

Phase 1 establishes the Swift package, SwiftUI app shell, Swift core model/storage layer, import facades, helper boundary, and a locally signed `.app` bundle.

第一阶段建立 Swift package、SwiftUI 应用壳、Swift Core 模型/存储层、导入 facade、helper 边界，以及本地签名的 `.app` 应用包。

Real CUR/ANI/INF decoding and private CGS cursor registration are implemented in follow-up phases.

真实 CUR/ANI/INF 解码和私有 CGS 鼠标注册会在后续阶段实现。
