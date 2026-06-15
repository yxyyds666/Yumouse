# Yumouse

Yumouse is a planned macOS 26+ cursor style manager written primarily in Swift and SwiftUI.

The project will modernize the cursor management ideas explored in Mousecape while using a new app architecture, a new Swift data model, and an independent Git repository.

## Scope

- macOS 26+ only
- SwiftUI full-window app
- Swift core for cursor set storage, import, preview, and management
- Minimal helper layer for private CoreGraphics/CGS cursor registration
- Import compatibility for Mousecape `.cape` files
- Import support for Windows `.cur`, `.ani`, and `.inf` cursor themes

## License Notice

Yumouse may reference implementation ideas from Mousecape, especially the system cursor replacement mechanism. Mousecape's original license restricts redistribution, use, and modification to personal and non-commercial purposes. Yumouse will retain appropriate copyright and license notices before any implementation derived from or closely based on Mousecape code is added.
