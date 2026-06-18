# Yumouse Cape Compatibility Design

## Goal

Yumouse should treat Mousecape `.cape` as the compatibility format for cursor conversion and application. Windows `.cur`, `.ani`, and `.inf` themes are converted into Mousecape-compatible cape data. Applying a cursor style should use cape semantics rather than Yumouse's current ad-hoc `CursorSet` payload as the authoritative runtime format.

This makes Yumouse a SwiftUI manager and converter around the Mousecape cursor replacement model, not a separate cursor registration model that only partially resembles Mousecape.

## Non-Goals

- Do not clone Mousecape's AppKit UI.
- Do not build a full cape editor in this phase.
- Do not support commercial redistribution beyond the existing Mousecape license constraints.
- Do not keep adding broad cursor-name aliases or guessed private cursor identifiers.

## Current Problem

The current implementation imports themes into Yumouse's `CursorSet` model, then applies a simplified helper payload directly through CGS. This created several failure modes:

- Windows aliases such as `UpArrow`, `Help`, `Person`, and `Pin` could overwrite the primary macOS role during import.
- Previous dynamic alias registration matched cursor names by substrings such as `arrow` and `ibeam`, which can register one image into unrelated system cursors.
- Repeated failed applies can leave global cursor registrations in a mixed state if the helper does not reset before applying.
- The payload shape is not the Mousecape cape dictionary, so tests can pass while runtime behavior still diverges from Mousecape.

The architectural fix is to use `.cape` as the conversion and application boundary.

## Architecture

Yumouse keeps three layers:

1. Import and conversion layer
2. Storage and preview layer
3. Mousecape-compatible apply layer

The import layer may still parse Windows themes with Swift parsers, but its canonical output is a Mousecape-compatible cape dictionary. The storage layer can preserve a small Yumouse metadata index for UI listing and previews, but every stored cursor set must either include a cape plist or be able to regenerate one deterministically. The apply layer accepts cape data and applies it with Mousecape-compatible reset, backup, and registration behavior.

## Cape Data Model

Generated cape data should use the Mousecape field names and structure:

- `CapeName`
- `Author`
- `Version`
- `Cursors`
- `FrameCount`
- `FrameDuration`
- `HotSpotX`
- `HotSpotY`
- `PointsWide`
- `PointsHigh`
- `Representations`

Each cursor entry key should be a Mousecape/macOS cursor identifier such as:

- `com.apple.coregraphics.Arrow`
- `com.apple.coregraphics.IBeam`
- `com.apple.coregraphics.IBeamXOR`
- `com.apple.coregraphics.Wait`
- `com.apple.cursor.2`
- `com.apple.cursor.7`
- `com.apple.cursor.12`
- `com.apple.cursor.19`
- `com.apple.cursor.23`

The converter should not invent identifiers by string matching. All mappings should come from an explicit table based on Mousecape's cursor map.

## Windows Theme Conversion

Windows themes are converted to cape entries by role priority. When multiple Windows roles map to the same macOS cursor target, primary roles win over aliases.

Examples:

- `Arrow`, `Normal`, and `Normal Select` are primary for `com.apple.coregraphics.Arrow`.
- `UpArrow` and `Alternate` should not overwrite the primary arrow entry.
- `Hand`, `Link`, and `Link Select` are primary for link/pointing cursors.
- `Help`, `Handwriting`, `Person`, and `Pin` should not overwrite the primary pointing hand entry.
- `Wait` and `Busy` should be preferred over unavailable or app-starting aliases for the main busy cursor.

The converter should preserve animation frames, frame duration, display size, hotspot, and PNG representations in the generated cape dictionary.

## Cape Import

Existing `.cape` import should remain supported, but it should be treated as already canonical. Yumouse may extract previews and metadata from it, but applying imported `.cape` files should use the cape data directly where possible.

If a cape contains identifiers Yumouse does not preview in the UI, the data should still be preserved for apply unless it is invalid.

## Apply Flow

The helper should apply cape data using Mousecape-compatible semantics:

1. Reset existing cursors before applying a new cape.
2. Back up default cursors once per session/state, matching Mousecape's backup behavior where feasible.
3. Iterate the cape `Cursors` dictionary by explicit identifier.
4. For each cursor, decode `Representations` into images.
5. Register the cursor using the Mousecape-compatible `CGSRegisterCursorWithImages` argument order.
6. For `com.apple.cursor.N` identifiers, use the same identifier model Mousecape uses; do not generate substring aliases.

Restore should reset to defaults and restore any saved Mousecape-compatible backups when available.

## Conversion UI

The current import UI can remain simple:

- Import `.cape`, `.cur`, `.ani`, or a Windows theme folder.
- Show previews using Yumouse's current preview UI.
- Apply the selected style through generated or imported cape data.
- Add a conversion/export action that writes a `.cape` file to disk.

The exported `.cape` should be usable by Mousecape when the data stays within Mousecape-compatible cursor identifiers and representation formats.

## Storage

For each cursor set, storage should contain:

- Yumouse metadata for listing and selection.
- Preview frame assets for the SwiftUI UI.
- A canonical cape plist file, for example `style.cape` or `cape.plist` inside the cursor set directory.

The app should avoid applying stale preview metadata if the cape data exists. The cape file is the authority for runtime apply.

## Error Handling

Conversion errors should identify the failing source file or role. Partial conversion is acceptable only if warnings are surfaced and the generated cape contains at least the primary arrow cursor when applying a full theme.

Apply errors should include the cape cursor identifier and CGS error code. If reset fails, apply must stop before registering new cursors.

## Testing

Tests should cover:

- Windows `.inf` conversion produces cape cursor identifiers with the correct priority.
- Low-priority aliases cannot overwrite primary cursor representations.
- `.cape` import preserves unknown but valid cursor identifiers.
- The helper source or helper tests enforce reset before apply.
- The CGS bridge source keeps the Mousecape-compatible function signature and does not use fuzzy alias matching.
- Exported `.cape` contains Mousecape field names and can be parsed back into the same cursor metadata.

Runtime CGS behavior is private API and cannot be fully verified in unit tests. Source-level regression tests and manual apply verification remain necessary.

## Rollout

Implementation should be incremental:

1. Add a cape model/serializer around Mousecape field names.
2. Convert Windows importer output into cape data.
3. Store generated/imported cape data with each cursor set.
4. Change helper apply to consume cape data.
5. Add `.cape` export for converted themes.
6. Keep the current UI while replacing the apply backend.

This avoids a full UI rewrite and focuses on the unstable compatibility boundary.
