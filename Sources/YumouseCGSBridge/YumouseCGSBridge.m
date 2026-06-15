#import "YumouseCGSBridge.h"
#import <ApplicationServices/ApplicationServices.h>

typedef int CGSConnectionID;
typedef int CGSCursorID;

extern CGSConnectionID CGSMainConnectionID(void);
extern CGError CGSRegisterCursorWithImages(
    CGSConnectionID cid,
    char *cursorName,
    bool setGlobally,
    bool instantly,
    CGSize cursorSize,
    CGPoint hotspot,
    NSUInteger frameCount,
    CGFloat frameDuration,
    CFArrayRef imageArray,
    int *seed
);
extern CGError CoreCursorUnregisterAll(CGSConnectionID cid);
extern CGError CoreCursorSet(CGSConnectionID cid, CGSCursorID cursorID);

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
        CGSizeMake(width, height),
        CGPointMake(hotspotX, hotspotY),
        (NSUInteger)frameCount,
        (CGFloat)frameDuration,
        images,
        &seed
    );
    return (int)error;
}

int YumouseCGSRestoreDefaults(void) {
    CGSConnectionID connection = CGSMainConnectionID();
    CGError error = CoreCursorUnregisterAll(connection);
    if (error != kCGErrorSuccess) {
        return (int)error;
    }
    for (int cursor = 0; cursor < 45; cursor++) {
        CoreCursorSet(connection, cursor);
    }
    return 0;
}
