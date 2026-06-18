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

@_silgen_name("CoreCursorUnregisterAll")
func CoreCursorUnregisterAll(_ cid: Int32) -> Int32

@_silgen_name("CoreCursorSet")
func CoreCursorSet(_ cid: Int32, _ cursorID: Int32) -> Int32

private func systemIdentifiers(forCapeIdentifier identifier: String) -> [String] {
    let role: SystemCursorRole?
    switch identifier.lowercased() {
    case "com.apple.coregraphics.arrow": role = .arrow
    case "com.apple.coregraphics.ibeam", "com.apple.coregraphics.ibeamxor", "com.apple.cursor.26": role = .iBeam
    case "com.apple.coregraphics.wait", "com.apple.cursor.4": role = .busy
    case "com.apple.cursor.2", "com.apple.cursor.13": role = .pointingHand
    case "com.apple.cursor.7": role = .crosshair
    case "com.apple.cursor.11": role = .closedHand
    case "com.apple.cursor.12": role = .openHand
    case "com.apple.cursor.19", "com.apple.cursor.28": role = .resizeLeftRight
    case "com.apple.cursor.23", "com.apple.cursor.32": role = .resizeUpDown
    default: role = nil
    }
    guard let role else { return expandedSystemIdentifiers([identifier]) }
    return expandedSystemIdentifiers(SystemCursorIdentifierMapper.identifiers(for: role))
}

private func expandedSystemIdentifiers(_ identifiers: [String]) -> [String] {
    var result: [String] = []
    for identifier in identifiers {
        let aliases = dynamicAliases(for: identifier)
        for alias in aliases where !result.contains(alias) {
            result.append(alias)
        }
    }
    return result
}

private func dynamicAliases(for identifier: String) -> [String] {
    guard let unmanagedArray = YumouseCGSCursorAliasesForIdentifier(identifier) else {
        return [identifier]
    }
    let aliases = unmanagedArray.takeRetainedValue() as NSArray
    let strings = aliases.compactMap { $0 as? String }
    return strings.isEmpty ? [identifier] : strings
}

enum HelperRuntimeError: Error, LocalizedError {
    case missingPayloadPath
    case missingAssetDirectory
    case noCursors
    case noFrames(SystemCursorRole)
    case invalidFrame(URL)
    case frameCountOutOfRange(SystemCursorRole, Int)
    case cgsApplyFailed(identifier: String, code: Int32)
    case cgsRestoreFailed(code: Int32)

    var errorDescription: String? {
        switch self {
        case .missingPayloadPath:
            "Missing payload path for apply command."
        case .missingAssetDirectory:
            "Payload does not include an asset directory."
        case .noCursors:
            "Payload contains no cursors."
        case .noFrames(let role):
            "Cursor role '\(role.rawValue)' contains no frames."
        case .invalidFrame(let url):
            "Unable to decode cursor frame at \(url.path)."
        case .frameCountOutOfRange(let role, let count):
            "Cursor role '\(role.rawValue)' has \(count) frames; CGS supports 1...24."
        case .cgsApplyFailed(let identifier, let code):
            "CGS failed to apply \(identifier) with code \(code)."
        case .cgsRestoreFailed(let code):
            "CGS failed to restore default cursors with code \(code)."
        }
    }
}

let arguments = Array(CommandLine.arguments.dropFirst())
let command = arguments.first ?? "help"

do {
    switch command {
    case "apply-cape":
        fputs("[helper] apply-cape\n", stderr)
        guard arguments.count >= 2 else { throw HelperRuntimeError.missingPayloadPath }
        let capeURL = URL(fileURLWithPath: arguments[1])
        let cape = try CapeDocument(propertyListData: Data(contentsOf: capeURL))
        fputs("[helper] loaded cape '\(cape.name)' with \(cape.cursors.count) cursors\n", stderr)
        try apply(cape)
        print("Applied \(cape.name)")
    case "apply":
        fputs("[helper] apply (payload)\n", stderr)
        guard arguments.count >= 2 else { throw HelperRuntimeError.missingPayloadPath }
        let payloadURL = URL(fileURLWithPath: arguments[1])
        let payload = try JSONDecoder.yumouse.decode(HelperPayload.self, from: Data(contentsOf: payloadURL))
        fputs("[helper] loaded payload '\(payload.cursorSetName)' with \(payload.cursors.count) cursors\n", stderr)
        try apply(payload)
        print("Applied \(payload.cursorSetName)")
    case "restore":
        fputs("[helper] restoring defaults\n", stderr)
        let code = YumouseCGSRestoreDefaults()
        fputs("[helper] restore code=\(code)\n", stderr)
        guard code == 0 else { throw HelperRuntimeError.cgsRestoreFailed(code: code) }
        print("Restored default cursors")
    case "list":
        fputs("[helper] listing registered cursors\n", stderr)
        let connection = CGSMainConnectionID()
        let candidates = (0...50).map { "com.apple.cursor.\($0)" } + [
            "com.apple.coregraphics.Arrow",
            "com.apple.coregraphics.ArrowS",
            "com.apple.coregraphics.IBeam",
            "com.apple.coregraphics.IBeamS",
            "com.apple.coregraphics.IBeamXOR",
            "com.apple.coregraphics.Wait",
            "com.apple.coregraphics.Alias",
            "com.apple.coregraphics.Copy",
            "com.apple.coregraphics.Move",
            "com.apple.coregraphics.ArrowCtx",
            "com.apple.coregraphics.Empty"
        ]
        for name in candidates {
            var size: size_t = 0
            let err = CGSGetRegisteredCursorDataSize(connection, (name as NSString).utf8String!, &size)
            if err == 0 && size > 0 {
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
    default:
        print("Usage: YumouseHelper apply-cape <cape.plist>|apply <payload.json>|restore|list")
        exit(0)
    }
} catch {
    fputs((error.localizedDescription + "\n"), stderr)
    exit(2)
}

private func resetCursors(_ connection: Int32) {
    let unregCode = CoreCursorUnregisterAll(connection)
    fputs("[helper] unregister all code=\(unregCode)\n", stderr)
    for cursorID in 0..<45 {
        _ = CoreCursorSet(connection, Int32(cursorID))
    }
    fputs("[helper] reset cursors done\n", stderr)
}

private func apply(_ cape: CapeDocument) throws {
    fputs("[helper] Cape has \(cape.cursors.count) cursors\n", stderr)
    guard !cape.cursors.isEmpty else { throw HelperRuntimeError.noCursors }
    let connection = CGSMainConnectionID()
    resetCursors(connection)

    for (identifier, cursor) in cape.cursors {
        guard !cursor.representations.isEmpty else { fputs("[helper] skip \(identifier) - no reps\n", stderr); continue }
        guard cursor.frameCount >= 1, cursor.frameCount <= 24 else {
            throw HelperRuntimeError.frameCountOutOfRange(.arrow, cursor.frameCount)
        }
        let images = try cursor.representations.map { data -> CGImage in
            guard let image = NSImage(data: data),
                  let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
                throw HelperRuntimeError.invalidFrame(URL(fileURLWithPath: identifier))
            }
            return cgImage
        }
        let imageArray = images as CFArray
        let targetIdentifiers = expandedSystemIdentifiers([identifier])
        for targetIdentifier in targetIdentifiers {
            let code = targetIdentifier.withCString { pointer in
                YumouseCGSApplyCursor(
                    pointer,
                    cursor.pointsWide,
                    cursor.pointsHigh,
                    cursor.hotSpotX,
                    cursor.hotSpotY,
                    UInt(cursor.frameCount),
                    cursor.frameDuration,
                    imageArray
                )
            }
            fputs("[helper] \(targetIdentifier) -> code=\(code) size=\(cursor.pointsWide)x\(cursor.pointsHigh) hotspot=\(cursor.hotSpotX),\(cursor.hotSpotY) frames=\(cursor.frameCount)\n", stderr)
            guard code == 0 else { throw HelperRuntimeError.cgsApplyFailed(identifier: targetIdentifier, code: code) }
        }
    }
    fputs("[helper] apply done\n", stderr)
}

private func apply(_ payload: HelperPayload) throws {
    fputs("[helper] payload has \(payload.cursors.count) cursors\n", stderr)
    guard !payload.cursors.isEmpty else { throw HelperRuntimeError.noCursors }
    guard let assetDirectoryPath = payload.assetDirectoryPath else { throw HelperRuntimeError.missingAssetDirectory }
    let assetDirectory = URL(fileURLWithPath: assetDirectoryPath, isDirectory: true)
    let connection = CGSMainConnectionID()
    resetCursors(connection)

    for cursor in payload.cursors {
        guard !cursor.frames.isEmpty else { throw HelperRuntimeError.noFrames(cursor.role) }
        guard cursor.frames.count <= 24 else { throw HelperRuntimeError.frameCountOutOfRange(cursor.role, cursor.frames.count) }
        let images = try cursor.frames.map { frame in
            let url = assetDirectory.appendingPathComponent(frame.imagePath)
            guard let image = NSImage(contentsOf: url),
                  let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
                throw HelperRuntimeError.invalidFrame(url)
            }
            return cgImage
        }
        let imageArray = images as CFArray
        let identifiers = expandedSystemIdentifiers(SystemCursorIdentifierMapper.identifiers(for: cursor.role))
        for identifier in identifiers {
            let code = identifier.withCString { pointer in
                YumouseCGSApplyCursor(
                    pointer,
                    cursor.displaySize.width,
                    cursor.displaySize.height,
                    cursor.hotspot.x,
                    cursor.hotspot.y,
                    UInt(images.count),
                    cursor.frames.first?.duration ?? 1.0,
                    imageArray
                )
            }
            fputs("[helper] payload \(identifier) -> code=\(code) size=\(cursor.displaySize.width)x\(cursor.displaySize.height) hotspot=\(cursor.hotspot.x),\(cursor.hotspot.y) frames=\(images.count)\n", stderr)
            guard code == 0 else { throw HelperRuntimeError.cgsApplyFailed(identifier: identifier, code: code) }
        }
    }
    fputs("[helper] payload apply done\n", stderr)
}
