# Yumouse

Yumouse 是一个面向 macOS 26+ 的现代鼠标样式管理器，使用 Swift、SwiftUI 和最小化的 helper 层实现。

Yumouse is a modern cursor style manager for macOS 26+, built with Swift, SwiftUI, and a small helper layer.

## 功能

- 导入 Mousecape `.cape` 文件，并解码其中的 cursor frame。
- 导入 Windows `.cur`、`.ani` 和 `.inf` 鼠标主题。
- 将导入的鼠标样式保存到本地库。
- 在主界面预览已导入的鼠标角色和图像。
- 通过 helper 调用私有 CoreGraphics/CGS API 应用鼠标样式。
- 通过 helper 恢复系统默认鼠标样式。
- 使用中文 SwiftUI 界面。

## 当前状态

Yumouse 仍处于开发阶段。导入、存储、预览、打包和 CGS helper 管线已经接通，但 CGS 属于 macOS 私有 API，可能在不同系统版本中失效、崩溃或需要额外权限。

请先在测试环境中使用，不建议直接用于生产或关键工作机器。

## 系统要求

- macOS 26+
- Swift 6.2+
- Xcode / SwiftPM 可用环境

## 构建和测试

运行测试：

```bash
swift test
```

构建 release：

```bash
swift build -c release
```

打包开发版 app：

```bash
bash scripts/package-app.sh 0.3.0 3
```

打包后会生成类似下面的应用包：

```text
dist/Yumouse_0.3.0.app
```

每次打包应递增版本号和 build 号。

## 使用说明

1. 打开 `Yumouse_<version>.app`。
2. 点击“导入”导入 `.cape`、`.cur`、`.ani` 或 Windows cursor theme 文件夹。
3. 在已导入列表中查看预览。
4. 点击“应用”尝试替换系统鼠标样式。
5. 如需恢复，使用“恢复默认”。

## 项目结构

```text
Sources/YumouseApp        SwiftUI app
Sources/YumouseCore       数据模型、存储、导入器、helper payload
Sources/YumouseHelper     命令行 helper，执行 apply/restore
Sources/YumouseCGSBridge  Objective-C CGS 私有 API bridge
Tests/YumouseCoreTests    单元测试
scripts/package-app.sh    本地开发打包脚本
```

## 开源贡献

欢迎贡献 issue、PR 和真实主题测试结果。尤其欢迎：

- 测试不同来源的 `.cur`、`.ani`、`.inf` 和 `.cape` 文件。
- 改进 Windows cursor role 到 macOS cursor role 的映射。
- 改进 `.cape` 动画帧和多倍率表示的兼容性。
- 优化 SwiftUI 预览和交互。
- 验证 macOS 26+ 上 CGS apply/restore 的实际兼容性。
- 补充文档、截图和使用指南。

提交 PR 前请先运行：

```bash
swift test
swift build -c release
```

## 许可证

Yumouse 参考并继承 Mousecape 的实现思路和部分私有 API 调用边界，因此使用 Mousecape 原仓库许可证。该许可证允许源码和二进制形式的再分发、使用和修改，但要求仅限个人利益，不得用于商业目的或盈利。

完整许可证见 [`LICENSE`](LICENSE)。

## 致谢

Yumouse 感谢 Mousecape 项目及其作者 Alex Zielenski 对 macOS cursor replacement 机制的探索。

Mousecape: https://github.com/alexzielenski/Mousecape
