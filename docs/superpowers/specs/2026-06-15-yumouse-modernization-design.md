# Yumouse Modernization Design

## Summary

Yumouse is a new macOS 26+ cursor style manager. It is not a continuation of the Mousecape codebase. It will be developed as an independent Swift/SwiftUI project that references Mousecape's cursor replacement ideas and private CoreGraphics/CGS API usage where needed.

The first version will provide a full-window macOS app for importing, managing, previewing, applying, and restoring cursor styles. It will support importing Mousecape `.cape` files but will not use `.cape` as its internal storage format.

## Decisions

- Project path: `/Users/yuxi/vscode源码/Yumouse`
- Repository: independent Git repository
- App name: `Yumouse`
- Platform: macOS 26 and newer only
- Main app language: Swift and SwiftUI
- Core logic language: Swift
- Helper boundary: a minimal helper may use C or Objective-C only for private CoreGraphics/CGS calls
- First-version feature scope: import, manage, preview, apply, and restore cursor styles
- `.cape` compatibility: import-only compatibility
- Commercial use: out of scope because Mousecape's license restricts use to personal and non-commercial purposes when its code or implementation is reused

## Goals

- Build a modern cursor manager with a clean Swift architecture.
- Avoid carrying over Mousecape's AppKit controller structure and Objective-C data layer.
- Preserve useful cursor replacement behavior from Mousecape through a tightly scoped helper.
- Support real-world Windows cursor themes, including `.cur`, `.ani`, and `.inf` imports.
- Keep the app understandable enough to later add a full cursor editor without rewriting the foundation.

## Non-Goals

- Support macOS versions below 26.
- Provide a menu-bar-only app in the first version.
- Provide a complete cursor editor in the first version.
- Provide `.cape` export or perfect two-way compatibility with Mousecape.
- Provide commercial distribution or monetization.
- Reuse Mousecape's Objective-C UI/controllers as production architecture.

## Architecture

Yumouse will be split into three layers.

### YumouseApp

The main SwiftUI app owns the window, navigation, import entry points, cursor set list, preview surface, apply/restore actions, and user-visible errors.

Responsibilities:

- Display cursor sets.
- Show current applied cursor set state.
- Start imports for `.cape`, `.cur`, `.ani`, and `.inf` cursor themes.
- Show import warnings and errors.
- Trigger apply and restore operations through the core facade.
- Persist user-facing preferences.

The app should not call private CoreGraphics/CGS APIs directly.

### YumouseCore

The Swift core owns data models, import pipelines, storage, preview preparation, and the public facade used by the app.

Responsibilities:

- Define the internal `CursorSet` model.
- Import `.cape` files into the internal model.
- Import Windows cursor themes into the internal model.
- Normalize cursor sizes, hotspots, frames, and durations.
- Store metadata and image assets under Application Support.
- Compile a `CursorSet` into the payload consumed by the helper.
- Provide a typed Swift interface for apply/restore operations.

### YumouseHelper

The helper is intentionally small. It exists to isolate private API calls and system cursor registration behavior.

Responsibilities:

- Receive a prepared cursor payload from the app/core.
- Convert payload images into CGImage values when needed.
- Register cursor images through private CoreGraphics/CGS API calls.
- Restore default system cursors.
- Return structured success or failure results.

The helper must not contain import logic, UI logic, or persistent model ownership.

## Data Model

Yumouse will use a new Swift `Codable` model instead of treating `.cape` plist files as the internal format.

Initial model shape:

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

The exact type names may change during implementation, but the model should keep these boundaries:

- Metadata is stored as Codable data.
- Image bytes are stored as separate files.
- Cursor roles are explicit enum values, not raw stringly typed keys throughout the app.
- Imported source information is tracked for debugging and future UI.

## Storage

Yumouse will store data under Application Support, for example:

```text
~/Library/Application Support/Yumouse/
  CursorSets/
    <cursor-set-id>/
      metadata.json
      frames/
        <role>-<frame-index>.png
```

This layout keeps cursor sets portable, inspectable, and easy to debug. SQLite is not required for the first version.

## Import Pipeline

All importers produce the same internal `CursorSet` result plus warnings and skipped roles.

### `.cape` Import

The `.cape` importer reads the old Mousecape plist shape, extracts cursor metadata and representations, writes images into Yumouse storage, and creates a `CursorSet`.

Compatibility is import-only. Yumouse does not promise to export `.cape` or preserve every Mousecape-specific metadata detail.

### `.cur` Import

The `.cur` importer parses ICO/CUR directory entries, decodes BMP-backed cursor frames, reads hotspots, and creates a one-cursor `CursorSet` mapped to Arrow by default.

Supported bit depths should include at least 32-bit, 24-bit, 8-bit palettized, 4-bit palettized, and 1-bit monochrome cursors.

### `.ani` Import

The `.ani` importer parses RIFF/ACON chunks, extracts frame rate data, decodes embedded icon frames, and preserves animation timing.

### `.inf` Theme Import

The `.inf` importer reads Windows cursor theme mappings, resolves referenced `.cur` and `.ani` files, maps Windows roles to macOS system cursor roles, and imports all supported files into a single `CursorSet`.

## Apply And Restore Flow

The main app does not call private APIs directly.

Apply flow:

1. User selects a cursor set and clicks Apply.
2. YumouseCore validates the cursor set and compiles a helper payload.
3. YumouseApp sends the payload to YumouseHelper.
4. YumouseHelper registers each cursor role through private CGS calls.
5. YumouseCore records the applied cursor set ID only after the helper reports success.
6. YumouseApp refreshes applied state in the UI.

Restore flow:

1. User clicks Restore.
2. YumouseApp asks YumouseHelper to restore default cursors.
3. YumouseCore clears the applied cursor set ID after success.
4. YumouseApp refreshes applied state in the UI.

## UI Scope

The first version uses a full-window SwiftUI app.

Initial screens:

- Main library window with cursor set list.
- Import entry area for `.cape`, `.cur`, `.ani`, and `.inf` folders.
- Cursor set detail/preview panel.
- Apply, Restore, Delete, and Show in Finder actions.
- Import result dialog with warnings, skipped roles, and errors.

Deferred UI:

- Full cursor editor.
- Manual hotspot editing.
- Per-role image replacement.
- Cloud sync.
- Theme marketplace.
- Built-in automatic updates.

## macOS 26 Strategy

Yumouse targets macOS 26 and newer only. It should prefer current APIs without compatibility fallbacks for macOS 11 through 15.

Implications:

- `SMAppService` can be used directly for helper/login item management.
- SwiftUI and AppKit integrations can assume macOS 26 behavior.
- No `@available` fallbacks are needed for older systems.
- CI/build settings should enforce macOS 26 as the minimum deployment target when tooling supports it.

## License And Attribution

Mousecape's license allows redistribution and modification only with the original copyright notice, conditions, and disclaimer retained, and only for personal/non-commercial use.

Yumouse will retain a `NOTICE.md` explaining Mousecape's influence and licensing restrictions. If any Mousecape-derived code is copied or closely translated, the relevant files must also retain appropriate attribution comments.

Yumouse should not be positioned as a commercial product unless all Mousecape-derived implementation is removed or replaced with independently licensed work.

## Risks

- Private CGS APIs may change in macOS 26 or later point releases.
- System Integrity Protection, app sandboxing, signing, and helper registration may constrain apply/restore behavior.
- Windows cursor files vary widely; importers need real-world fixture testing.
- `.cape` compatibility may expose edge cases from older Mousecape data.
- Helper failure modes must be visible and recoverable from the UI.

## Validation Criteria

The first implementation phase is complete when:

- The Yumouse project builds as a macOS 26+ SwiftUI app.
- The repository has clear initial commits.
- The app can import a `.cape` file into Yumouse storage.
- The app can import a Windows cursor theme folder such as `守岸人`.
- The app can preview cursor frames and animation timing.
- The app can apply at least the Arrow cursor role through the helper.
- The app can restore the default system cursor.
- The app persists cursor sets and reloads them after restart.

## Open Implementation Notes

- The helper communication transport is intentionally not fixed in this design. It can be direct executable invocation, XPC, or a login item style helper. The implementation plan should compare these options.
- The first version should avoid sandboxing until cursor replacement constraints are better understood.
- Importers should be written in Swift even when porting behavior from the current Mousecape branch.
