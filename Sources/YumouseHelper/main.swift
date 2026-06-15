import AppKit
import Foundation
import YumouseCGSBridge
import YumouseCore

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
    case "apply":
        guard arguments.count >= 2 else { throw HelperRuntimeError.missingPayloadPath }
        let payloadURL = URL(fileURLWithPath: arguments[1])
        let payload = try JSONDecoder.yumouse.decode(HelperPayload.self, from: Data(contentsOf: payloadURL))
        try apply(payload)
        print("Applied \(payload.cursorSetName)")
    case "restore":
        let code = YumouseCGSRestoreDefaults()
        guard code == 0 else { throw HelperRuntimeError.cgsRestoreFailed(code: code) }
        print("Restored default cursors")
    default:
        print("Usage: YumouseHelper apply <payload.json>|restore")
        exit(0)
    }
} catch {
    fputs((error.localizedDescription + "\n"), stderr)
    exit(2)
}

private func apply(_ payload: HelperPayload) throws {
    guard !payload.cursors.isEmpty else { throw HelperRuntimeError.noCursors }
    guard let assetDirectoryPath = payload.assetDirectoryPath else { throw HelperRuntimeError.missingAssetDirectory }
    let assetDirectory = URL(fileURLWithPath: assetDirectoryPath, isDirectory: true)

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
        let identifiers = SystemCursorIdentifierMapper.identifiers(for: cursor.role)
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
            guard code == 0 else { throw HelperRuntimeError.cgsApplyFailed(identifier: identifier, code: code) }
        }
    }
}
