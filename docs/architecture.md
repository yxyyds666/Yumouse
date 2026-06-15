# Yumouse Architecture / Yumouse 架构

Yumouse is split into three boundaries.

Yumouse 分为三个边界。

## YumouseApp

SwiftUI UI layer. It displays cursor sets, starts import flows, and triggers apply/restore through `YumouseLibrary`.

SwiftUI UI 层。负责显示鼠标样式集合、启动导入流程，并通过 `YumouseLibrary` 触发应用/恢复。

## YumouseCore

Swift business logic. It owns models, file storage, import facades, and helper payload compilation.

Swift 业务逻辑层。负责模型、文件存储、导入 facade 和 helper payload 编译。

## YumouseHelper

Minimal helper boundary. Phase 1 only defines the boundary. Private CGS cursor registration is wired in a later implementation phase.

最小 helper 边界。第一阶段只定义边界；私有 CGS 鼠标注册会在后续实现阶段接入。
