#pragma once

#include <CoreFoundation/CoreFoundation.h>
#include <CoreGraphics/CoreGraphics.h>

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

int YumouseCGSRestoreDefaults(void);

CFArrayRef YumouseCGSCursorAliasesForIdentifier(const char *identifier);
