#import "YumouseCGSBridge.h"
#import <ApplicationServices/ApplicationServices.h>
#import <Foundation/Foundation.h>

typedef int CGSConnectionID;
typedef int CGSCursorID;

extern CGSConnectionID CGSMainConnectionID(void);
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
extern char *CGSCursorNameForSystemCursor(CGSCursorID cursorID);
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

static int YumouseRegisterCursor(NSString *identifier, CGSize size, CGPoint hotspot, NSUInteger frameCount, CGFloat frameDuration, CFArrayRef images) {
    int seed = 0;
    CGError error = CGSRegisterCursorWithImages(
        CGSMainConnectionID(),
        (char *)identifier.UTF8String,
        true,
        true,
        frameCount,
        images,
        size,
        hotspot,
        &seed,
        CGRectMake(0, 0, size.width, size.height),
        frameDuration,
        0
    );
    return (int)error;
}

static int YumouseRestoreMousecapeBackup(CGSConnectionID connection, NSString *identifier) {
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
        if (images != NULL) {
            CFRelease(images);
        }
        return copyError == kCGErrorSuccess ? -2 : (int)copyError;
    }

    int registerError = YumouseRegisterCursor(identifier, size, hotspot, frameCount, frameDuration, images);
    CFRelease(images);
    if (registerError != 0) {
        return registerError;
    }

    CGSRemoveRegisteredCursor(connection, (char *)backupIdentifier.UTF8String, false);
    return 0;
}

static int YumouseRemoveCursor(CGSConnectionID connection, NSString *identifier) {
    CGSRemoveRegisteredCursor(connection, (char *)identifier.UTF8String, false);
    CGSRemoveRegisteredCursor(connection, (char *)identifier.UTF8String, true);
    return 0;
}

static int YumouseRegisterArrowFromSystemSlot(CGSConnectionID connection) {
    CGSize size = CGSizeZero;
    CGPoint hotspot = CGPointZero;
    NSUInteger frameCount = 0;
    CGFloat frameDuration = 1.0;
    CFArrayRef images = NULL;
    CGError copyError = CGSCopyRegisteredCursorImages(connection, "com.apple.cursor.24", &size, &hotspot, &frameCount, &frameDuration, &images);
    if (copyError != kCGErrorSuccess || images == NULL || CFArrayGetCount(images) == 0) {
        if (images != NULL) {
            CFRelease(images);
        }
        return copyError == kCGErrorSuccess ? -3 : (int)copyError;
    }

    NSArray<NSString *> *arrowIdentifiers = @[
        @"com.apple.coregraphics.Arrow",
        @"com.apple.coregraphics.ArrowS",
        @"com.apple.coregraphics.ArrowCtx"
    ];
    for (NSString *identifier in arrowIdentifiers) {
        int error = YumouseRegisterCursor(identifier, size, hotspot, frameCount, frameDuration, images);
        if (error != 0) {
            CFRelease(images);
            return error;
        }
    }
    CFRelease(images);
    return 0;
}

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
    CGError error = CGSRegisterCursorWithImages(
        CGSMainConnectionID(),
        (char *)identifier,
        true,
        true,
        (NSUInteger)frameCount,
        images,
        CGSizeMake(width, height),
        CGPointMake(hotspotX, hotspotY),
        &seed,
        CGRectMake(0, 0, width, height),
        (CGFloat)frameDuration,
        0
    );
    return (int)error;
}

int YumouseCGSSetCursorWithID(int cursorID) {
    return (int)CoreCursorSet(CGSMainConnectionID(), cursorID);
}

CFArrayRef YumouseCGSCursorAliasesForIdentifier(const char *identifier) {
    if (identifier == NULL) {
        return CFBridgingRetain(@[]);
    }

    NSString *baseIdentifier = [NSString stringWithUTF8String:identifier];
    if (!baseIdentifier.length) {
        return CFBridgingRetain(@[]);
    }

    NSMutableArray<NSString *> *aliases = [NSMutableArray arrayWithObject:baseIdentifier];
    BOOL needsArrowAliases = [baseIdentifier isEqualToString:@"com.apple.coregraphics.Arrow"];
    BOOL needsIBeamAliases = [baseIdentifier isEqualToString:@"com.apple.coregraphics.IBeam"];
    if (!needsArrowAliases && !needsIBeamAliases) {
        return CFBridgingRetain(aliases);
    }

    for (CGSCursorID cursorID = 0; cursorID <= 127; cursorID++) {
        char *cursorName = CGSCursorNameForSystemCursor(cursorID);
        if (cursorName == NULL) {
            continue;
        }

        NSString *alias = [NSString stringWithUTF8String:cursorName];
        if (!alias.length || [aliases containsObject:alias]) {
            continue;
        }

        BOOL matchesArrow = needsArrowAliases && [alias rangeOfString:@"arrow" options:NSCaseInsensitiveSearch].location != NSNotFound;
        BOOL matchesIBeam = needsIBeamAliases && ([alias rangeOfString:@"ibeam" options:NSCaseInsensitiveSearch].location != NSNotFound || [alias rangeOfString:@"i-beam" options:NSCaseInsensitiveSearch].location != NSNotFound);
        if (matchesArrow || matchesIBeam) {
            [aliases addObject:alias];
        }
    }

    return CFBridgingRetain(aliases);
}

int YumouseCGSRestoreDefaults(void) {
    CGSConnectionID connection = CGSMainConnectionID();
    NSArray<NSString *> *defaultCursors = @[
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

    for (NSString *identifier in defaultCursors) {
        YumouseRemoveCursor(connection, YumouseBackupIdentifier(identifier));
        YumouseRemoveCursor(connection, identifier);
    }

    CGError error = CoreCursorUnregisterAll(connection);
    if (error != kCGErrorSuccess) {
        return (int)error;
    }
    for (int cursor = 0; cursor < 45; cursor++) {
        CoreCursorSet(connection, cursor);
    }
    int arrowError = YumouseRegisterArrowFromSystemSlot(connection);
    if (arrowError != 0) {
        return arrowError;
    }
    return 0;
}
