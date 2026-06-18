import AppKit
import Foundation
import YumouseCGSBridge
import YumouseCore

@_silgen_name("CGSMainConnectionID")
func CGSMainConnectionID() -> Int32

@_silgen_name("CGSGetRegisteredCursorDataSize")
func CGSGetRegisteredCursorDataSize(_ cid: Int32, _ cursorName: UnsafePointer<CChar>, _ size: UnsafeMutablePointer<size_t>) -> Int32

@_silgen_name("CGSCopyRegisteredCursorImages")
func CGSCopyRegisteredCursorImages(_ cid: Int32, _ cursorName: UnsafePointer<CChar>, _ imageSize: UnsafeMutablePointer<CGSize>, _ hotSpot: UnsafeMutablePointer<CGPoint>, _ frameCount: UnsafeMutablePointer<UInt>, _ frameDuration: UnsafeMutablePointer<CGFloat>, _ imageArray: UnsafeMutablePointer<CFArray?>) -> Int32

enum HelperRuntimeError: Error, LocalizedError {
    case missingPayloadPath
    case noCursors
    case invalidFrame(identifier: String)
    case frameCountOutOfRange(identifier: String, count: Int)
    case cgsPrepareFailed(code: Int32)
    case cgsApplyFailed(identifier: String, code: Int32)
    case cgsRestoreFailed(code: Int32)

    var errorDescription: String? {
        switch self {
        case .missingPayloadPath:
            "Missing path argument for apply command."
        case .noCursors:
            "Theme contains no cursors."
        case .invalidFrame(let identifier):
            "Unable to decode a cursor frame for '\(identifier)'."
        case .frameCountOutOfRange(let identifier, let count):
            "Cursor '\(identifier)' has \(count) frames; CGS supports 1...24."
        case .cgsPrepareFailed(let code):
            "CGS failed to reset/backup cursors before applying (code \(code))."
        case .cgsApplyFailed(let identifier, let code):
            "CGS failed to apply '\(identifier)' (code \(code))."
        case .cgsRestoreFailed(let code):
            "CGS failed to restore default cursors (code \(code))."
        }
    }
}

let arguments = Array(CommandLine.arguments.dropFirst())
let command = arguments.first ?? "help"

do {
    switch command {
    case "apply-xms":
        guard arguments.count >= 2 else { throw HelperRuntimeError.missingPayloadPath }
        let bundleURL = URL(fileURLWithPath: arguments[1], isDirectory: true)
        let document = try XMSDocument(contentsOf: bundleURL)
        fputs("[helper] loaded xms '\(document.name)' with \(document.cursors.count) cursors\n", stderr)
        try apply(document)
        print("Applied \(document.name)")
    case "apply-cape":
        guard arguments.count >= 2 else { throw HelperRuntimeError.missingPayloadPath }
        let capeURL = URL(fileURLWithPath: arguments[1])
        let cape = try CapeDocument(propertyListData: Data(contentsOf: capeURL))
        let document = try XMSCapeBridge.xmsDocument(from: cape)
        fputs("[helper] loaded cape '\(document.name)' with \(document.cursors.count) cursors\n", stderr)
        try apply(document)
        print("Applied \(document.name)")
    case "restore":
        fputs("[helper] restoring defaults\n", stderr)
        let code = YumouseCGSRestoreDefaults()
        guard code == 0 else { throw HelperRuntimeError.cgsRestoreFailed(code: code) }
        print("Restored default cursors")
    case "list":
        listRegisteredCursors()
    default:
        print("Usage: YumouseHelper apply-xms <bundle.xms>|apply-cape <cape.plist>|restore|list")
        exit(0)
    }
} catch {
    fputs(error.localizedDescription + "\n", stderr)
    exit(2)
}

// MARK: - Apply

/// Applies an XMSDocument by registering each cursor. For most identifiers this
/// registers under the exact identifier; for com.apple.coregraphics.Arrow /
/// .IBeam it fans out to the dynamic alias slots (the mechanism that actually
/// changes the main arrow on macOS 26), matching the working Mousecape fork.
private func apply(_ document: XMSDocument) throws {
    guard !document.cursors.isEmpty else { throw HelperRuntimeError.noCursors }

    let prepareCode = YumouseCGSPrepareForApply()
    fputs("[helper] prepare code=\(prepareCode)\n", stderr)
    guard prepareCode == 0 else { throw HelperRuntimeError.cgsPrepareFailed(code: prepareCode) }

    for (identifier, cursor) in document.cursors {
        let frameCount = cursor.frames.count
        guard frameCount >= 1, frameCount <= 24 else {
            throw HelperRuntimeError.frameCountOutOfRange(identifier: identifier, count: frameCount)
        }

        // One CGImage per scale representation: each scale's frames stacked
        // vertically into a single strip, as CGS expects.
        let images = try stripImages(for: cursor, identifier: identifier)
        guard !images.isEmpty else { throw HelperRuntimeError.invalidFrame(identifier: identifier) }
        let imageArray = images as CFArray

        for target in aliases(for: identifier) {
            // Skip an alias that the document defines on its own — its own
            // entry takes precedence (matches the working fork).
            if target != identifier, document.cursors[target] != nil { continue }
            let code = target.withCString { pointer in
                YumouseCGSApplyCursor(
                    pointer,
                    cursor.displaySize.width,
                    cursor.displaySize.height,
                    cursor.hotSpot.x,
                    cursor.hotSpot.y,
                    UInt(frameCount),
                    cursor.frames.first?.duration ?? 1.0,
                    imageArray
                )
            }
            fputs("[helper] \(target) (via \(identifier)) -> code=\(code) frames=\(frameCount)\n", stderr)
            guard code == 0 else { throw HelperRuntimeError.cgsApplyFailed(identifier: target, code: code) }
        }
    }
    fputs("[helper] apply done\n", stderr)
}

/// Identifiers to register a cursor's image under. For Arrow/IBeam this expands
/// to the system's matching cursor-name slots via the CGS bridge.
private func aliases(for identifier: String) -> [String] {
    guard let unmanaged = YumouseCGSCursorAliasesForIdentifier(identifier) else { return [identifier] }
    let array = unmanaged.takeRetainedValue() as NSArray
    let strings = array.compactMap { $0 as? String }
    return strings.isEmpty ? [identifier] : strings
}

/// Builds one stacked CGImage per scale, ordered smallest scale first, with
/// frames stacked top-to-bottom (frame 0 at the top).
private func stripImages(for cursor: XMSCursor, identifier: String) throws -> [CGImage] {
    let scales = Set(cursor.frames.flatMap { $0.scales.keys })
        .sorted { (Int($0.dropLast()) ?? .max) < (Int($1.dropLast()) ?? .max) }

    var result: [CGImage] = []
    for scale in scales {
        let frameImages: [CGImage] = try cursor.frames.compactMap { frame in
            guard let data = frame.scales[scale] else { return nil }
            guard let image = NSBitmapImageRep(data: data)?.cgImage else {
                throw HelperRuntimeError.invalidFrame(identifier: identifier)
            }
            return image
        }
        guard frameImages.count == cursor.frames.count, let strip = stackVertically(frameImages) else {
            continue
        }
        result.append(strip)
    }
    return result
}

private func stackVertically(_ images: [CGImage]) -> CGImage? {
    guard let first = images.first else { return nil }
    let width = first.width
    let frameHeight = first.height
    let totalHeight = frameHeight * images.count
    guard let context = CGContext(
        data: nil, width: width, height: totalHeight,
        bitsPerComponent: 8, bytesPerRow: width * 4,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }

    for (index, image) in images.enumerated() {
        // CGContext origin is bottom-left; frame 0 must be at the top.
        let y = (images.count - 1 - index) * frameHeight
        context.draw(image, in: CGRect(x: 0, y: y, width: width, height: frameHeight))
    }
    return context.makeImage()
}

// MARK: - List (diagnostics)

private func listRegisteredCursors() {
    let connection = CGSMainConnectionID()
    let candidates = (0...50).map { "com.apple.cursor.\($0)" } + [
        "com.apple.coregraphics.Arrow",
        "com.apple.coregraphics.IBeam",
        "com.apple.coregraphics.IBeamXOR",
        "com.apple.coregraphics.Wait"
    ]
    for name in candidates {
        var size: size_t = 0
        let err = CGSGetRegisteredCursorDataSize(connection, (name as NSString).utf8String!, &size)
        guard err == 0, size > 0 else { continue }
        var imageSize = CGSize.zero
        var hotSpot = CGPoint.zero
        var frameCount: UInt = 0
        var frameDuration: CGFloat = 0
        var images: CFArray?
        let copyErr = CGSCopyRegisteredCursorImages(connection, (name as NSString).utf8String!, &imageSize, &hotSpot, &frameCount, &frameDuration, &images)
        if copyErr == 0, images != nil {
            print("\(name): size=\(Int(imageSize.width))x\(Int(imageSize.height)) hotspot=\(hotSpot.x),\(hotSpot.y) frames=\(frameCount)")
        } else {
            print("\(name): registered but copy failed")
        }
    }
}
