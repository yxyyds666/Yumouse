#pragma once

#include <CoreFoundation/CoreFoundation.h>
#include <CoreGraphics/CoreGraphics.h>

// Registers a single cursor by its exact identifier, using the verified
// Mousecape-compatible CGSRegisterCursorWithImages signature. `images` is an
// array of CGImageRef, one per scale representation (each a vertically
// stacked frame strip). Returns a CGError (0 == success).
int YumouseCGSApplyCursor(
    const char *identifier,
    double width,
    double height,
    double hotspotX,
    double hotspotY,
    unsigned long frameCount,
    double frameDuration,
    CFArrayRef images
);

// Prepares for applying a new theme exactly as Mousecape mousecloak does at
// the start of applyCape: restore any existing backups + unregister all, then
// back up the current default cursors so a later restore can recover them.
// Returns a CGError (0 == success).
int YumouseCGSPrepareForApply(void);

// Restores the system default cursors (mirrors Mousecape mousecloak restore:
// restore backed-up cursors, then CoreCursorUnregisterAll + reseat slots).
int YumouseCGSRestoreDefaults(void);

// Returns the identifiers an image should be registered under. For
// com.apple.coregraphics.Arrow / .IBeam this enumerates the system cursor
// names and includes every slot whose name contains "arrow" / "ibeam" — the
// mechanism that actually changes the main arrow on macOS 26. Other
// identifiers return just themselves. Ownership follows the Create Rule.
CFArrayRef YumouseCGSCursorAliasesForIdentifier(const char *identifier);
