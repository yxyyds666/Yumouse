#import "YumouseCGSBridge.h"
#import <ApplicationServices/ApplicationServices.h>
#import <Foundation/Foundation.h>

typedef int CGSConnectionID;
typedef int CGSCursorID;

extern CGSConnectionID CGSMainConnectionID(void);

// Signature verified against the user's WORKING local Mousecape fork
// (/Users/yuxi/vscode源码/Mousecape) which successfully overrides the arrow on
// macOS 26. This is the 12-arg form (frameCount, imageArray, size, hotspot,
// seed, bounds, frameDuration, repeatCount) — NOT the stale 10-arg GitHub
// master form.
extern CGError CGSRegisterCursorWithImages(
    CGSConnectionID cid,
    char *cursorName,
    bool setGlobally,
    bool instantly,
    NSUInteger frameCount,
    CFArrayRef imageArray,
    CGSize cursorSize,
    CGPoint hotspot,
    int *seed,
    CGRect bounds,
    CGFloat frameDuration,
    NSInteger repeatCount
);
extern CGError CoreCursorUnregisterAll(CGSConnectionID cid);
extern CGError CoreCursorSet(CGSConnectionID cid, CGSCursorID cursorID);
extern char *CGSCursorNameForSystemCursor(CGSCursorID cursor);
extern CGError CGSGetRegisteredCursorDataSize(CGSConnectionID cid, char *cursorName, size_t *size);
extern CGError CGSCopyRegisteredCursorImages(CGSConnectionID cid, char *cursorName, CGSize *imageSize, CGPoint *hotSpot, NSUInteger *frameCount, CGFloat *frameDuration, CFArrayRef *imageArray);
extern CGError CGSRemoveRegisteredCursor(CGSConnectionID cid, char *cursorName, bool unknownFlag);

static NSString *YumouseBackupIdentifier(NSString *identifier) {
    return [@"com.alexzielenski.mousecape." stringByAppendingString:identifier];
}

static BOOL YumouseIsCursorRegistered(CGSConnectionID connection, NSString *identifier) {
    size_t size = 0;
    CGError error = CGSGetRegisteredCursorDataSize(connection, (char *)identifier.UTF8String, &size);
    return error == kCGErrorSuccess && size > 0;
}

static NSArray<NSString *> *YumouseDefaultCursors(void) {
    return @[
        @"com.apple.coregraphics.Arrow",
        @"com.apple.coregraphics.IBeam",
        @"com.apple.coregraphics.IBeamXOR",
        @"com.apple.coregraphics.Alias",
        @"com.apple.coregraphics.Copy",
        @"com.apple.coregraphics.Move",
        @"com.apple.coregraphics.ArrowCtx",
        @"com.apple.coregraphics.Wait",
        @"com.apple.coregraphics.Empty"
    ];
}

// MARK: - Register (12-arg, matching the working fork)

int YumouseCGSApplyCursor(
    const char *identifier,
    double width,
    double height,
    double hotspotX,
    double hotspotY,
    unsigned long frameCount,
    double frameDuration,
    CFArrayRef images
) {
    if (identifier == NULL || images == NULL || frameCount < 1 || frameCount > 24) {
        return -1;
    }
    int seed = 0;
    CGSize size = CGSizeMake(width, height);
    CGPoint hotspot = CGPointMake(hotspotX, hotspotY);
    CGError error = CGSRegisterCursorWithImages(
        CGSMainConnectionID(),
        (char *)identifier,
        true,
        true,
        (NSUInteger)frameCount,
        images,
        size,
        hotspot,
        &seed,
        CGRectMake(hotspot.x, hotspot.y, size.width, size.height),
        (CGFloat)frameDuration,
        0
    );
    return (int)error;
}

// MARK: - Dynamic aliases (the mechanism that actually changes the arrow)

CFArrayRef YumouseCGSCursorAliasesForIdentifier(const char *identifier) {
    if (identifier == NULL) {
        return CFBridgingRetain(@[]);
    }
    NSString *base = [NSString stringWithUTF8String:identifier];
    if (!base.length) {
        return CFBridgingRetain(@[]);
    }

    NSMutableArray<NSString *> *aliases = [NSMutableArray arrayWithObject:base];
    BOOL needsArrow = [base isEqualToString:@"com.apple.coregraphics.Arrow"];
    BOOL needsIBeam = [base isEqualToString:@"com.apple.coregraphics.IBeam"];
    if (!needsArrow && !needsIBeam) {
        return CFBridgingRetain(aliases);
    }

    for (CGSCursorID cursor = 0; cursor <= 127; cursor++) {
        char *cursorName = CGSCursorNameForSystemCursor(cursor);
        if (cursorName == NULL) {
            continue;
        }
        NSString *alias = [NSString stringWithUTF8String:cursorName];
        if (!alias.length || [aliases containsObject:alias]) {
            continue;
        }
        BOOL matchesArrow = needsArrow && [alias rangeOfString:@"arrow" options:NSCaseInsensitiveSearch].location != NSNotFound;
        BOOL matchesIBeam = needsIBeam && ([alias rangeOfString:@"ibeam" options:NSCaseInsensitiveSearch].location != NSNotFound || [alias rangeOfString:@"i-beam" options:NSCaseInsensitiveSearch].location != NSNotFound);
        if (matchesArrow || matchesIBeam) {
            [aliases addObject:alias];
        }
    }
    return CFBridgingRetain(aliases);
}

// MARK: - Register from an existing CFArray (backup/restore reuse)

static int YumouseRegisterRaw(CGSConnectionID connection, NSString *identifier, CGSize size, CGPoint hotspot, NSUInteger frameCount, CGFloat frameDuration, CFArrayRef images) {
    int seed = 0;
    CGError error = CGSRegisterCursorWithImages(
        connection, (char *)identifier.UTF8String, true, true,
        frameCount, images, size, hotspot, &seed,
        CGRectMake(hotspot.x, hotspot.y, size.width, size.height),
        frameDuration, 0
    );
    return (int)error;
}

static int YumouseRestoreBackup(CGSConnectionID connection, NSString *identifier) {
    NSString *backupIdentifier = YumouseBackupIdentifier(identifier);
    if (!YumouseIsCursorRegistered(connection, backupIdentifier)) {
        return 0;
    }
    CGSize size = CGSizeZero;
    CGPoint hotspot = CGPointZero;
    NSUInteger frameCount = 0;
    CGFloat frameDuration = 1.0;
    CFArrayRef images = NULL;
    CGError copyError = CGSCopyRegisteredCursorImages(connection, (char *)backupIdentifier.UTF8String, &size, &hotspot, &frameCount, &frameDuration, &images);
    if (copyError != kCGErrorSuccess || images == NULL || CFArrayGetCount(images) == 0) {
        if (images != NULL) { CFRelease(images); }
        return copyError == kCGErrorSuccess ? -2 : (int)copyError;
    }
    int registerError = YumouseRegisterRaw(connection, identifier, size, hotspot, frameCount, frameDuration, images);
    CFRelease(images);
    if (registerError != 0) { return registerError; }
    CGSRemoveRegisteredCursor(connection, (char *)backupIdentifier.UTF8String, false);
    return 0;
}

static void YumouseBackupCursor(CGSConnectionID connection, NSString *identifier) {
    if (!YumouseIsCursorRegistered(connection, identifier)) { return; }
    NSString *backupIdentifier = YumouseBackupIdentifier(identifier);
    if (YumouseIsCursorRegistered(connection, backupIdentifier)) { return; }

    CGSize size = CGSizeZero;
    CGPoint hotspot = CGPointZero;
    NSUInteger frameCount = 0;
    CGFloat frameDuration = 1.0;
    CFArrayRef images = NULL;
    CGError copyError = CGSCopyRegisteredCursorImages(connection, (char *)identifier.UTF8String, &size, &hotspot, &frameCount, &frameDuration, &images);
    if (copyError != kCGErrorSuccess || images == NULL || CFArrayGetCount(images) == 0) {
        if (images != NULL) { CFRelease(images); }
        return;
    }
    YumouseRegisterRaw(connection, backupIdentifier, size, hotspot, frameCount, frameDuration, images);
    CFRelease(images);
}

static int YumouseResetAllCursors(CGSConnectionID connection) {
    for (NSString *identifier in YumouseDefaultCursors()) {
        int backupError = YumouseRestoreBackup(connection, identifier);
        if (backupError != 0) { return backupError; }
    }
    CGError error = CoreCursorUnregisterAll(connection);
    if (error != kCGErrorSuccess) { return (int)error; }
    for (int cursor = 0; cursor < 45; cursor++) {
        CoreCursorSet(connection, cursor);
    }
    return 0;
}

int YumouseCGSPrepareForApply(void) {
    CGSConnectionID connection = CGSMainConnectionID();
    int resetError = YumouseResetAllCursors(connection);
    if (resetError != 0) { return resetError; }
    // backupAllCursors(): skip if Arrow backup already exists.
    if (!YumouseIsCursorRegistered(connection, YumouseBackupIdentifier(@"com.apple.coregraphics.Arrow"))) {
        for (NSString *identifier in YumouseDefaultCursors()) {
            YumouseBackupCursor(connection, identifier);
        }
    }
    return 0;
}

int YumouseCGSRestoreDefaults(void) {
    CGSConnectionID connection = CGSMainConnectionID();
    return YumouseResetAllCursors(connection);
}

