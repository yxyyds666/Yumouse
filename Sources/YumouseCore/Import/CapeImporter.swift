import AppKit
import Foundation

public struct CapeImporter: Sendable {
    public init() {}

    public func importCape(at url: URL, assetRootDirectory: URL? = nil) -> ImportResult {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return ImportResult(cursorSet: nil, errors: [.fileNotFound(url.path)])
        }

        guard url.pathExtension.lowercased() == "cape" else {
            return ImportResult(cursorSet: nil, errors: [.unsupportedFileType(url.pathExtension)])
        }

        let data: Data
        let capeDocument: CapeDocument
        do {
            data = try Data(contentsOf: url)
            capeDocument = try CapeDocument(propertyListData: data)
        } catch let error as ImportError {
            return ImportResult(cursorSet: nil, errors: [error])
        } catch {
            return ImportResult(cursorSet: nil, errors: [.invalidCape(error.localizedDescription)])
        }

        guard let dictionary = (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any] else {
            return ImportResult(cursorSet: nil, errors: [.invalidCape("Unable to read cape plist")])
        }

        let name = dictionary["CapeName"] as? String ?? url.deletingPathExtension().lastPathComponent
        let author = dictionary["Author"] as? String
        let id = UUID()
        let assetBase = assetRootDirectory?.appendingPathComponent(id.uuidString, isDirectory: true)

        do {
            let decoded = try decodeCursors(from: dictionary, assetBase: assetBase)
            let cursorSet = CursorSet(id: id, name: name, author: author, source: .cape(originalPath: url.path), cursors: decoded.cursors, capePath: "cape.plist")
            let xmsDocument = try? XMSCapeBridge.xmsDocument(from: capeDocument)
            return ImportResult(cursorSet: cursorSet, capeDocument: capeDocument, xmsDocument: xmsDocument, warnings: decoded.warnings)
        } catch let error as ImportError {
            return ImportResult(cursorSet: nil, errors: [error])
        } catch {
            return ImportResult(cursorSet: nil, errors: [.invalidCape(error.localizedDescription)])
        }
    }

    private func decodeCursors(from dictionary: [String: Any], assetBase: URL?) throws -> (cursors: [SystemCursorRole: CursorAsset], warnings: [ImportWarning]) {
        guard let rawCursors = dictionary["Cursors"] as? [String: Any] else {
            return ([:], [])
        }

        var cursors: [SystemCursorRole: CursorAsset] = [:]
        var warnings: [ImportWarning] = []
        for (identifier, value) in rawCursors {
            guard let role = Self.role(forCapeIdentifier: identifier) else {
                warnings.append(.skippedRole(identifier))
                continue
            }
            guard let cursor = value as? [String: Any] else {
                warnings.append(.skippedRole(identifier))
                continue
            }
            do {
                cursors[role] = try decodeAsset(from: cursor, role: role, assetBase: assetBase)
            } catch {
                warnings.append(.skippedRole("\(identifier): \(error.localizedDescription)"))
            }
        }
        return (cursors, warnings)
    }

    private func decodeAsset(from cursor: [String: Any], role: SystemCursorRole, assetBase: URL?) throws -> CursorAsset {
        guard let frameCount = (cursor["FrameCount"] as? NSNumber)?.intValue,
              let frameDuration = (cursor["FrameDuration"] as? NSNumber)?.doubleValue,
              let hotSpotX = (cursor["HotSpotX"] as? NSNumber)?.doubleValue,
              let hotSpotY = (cursor["HotSpotY"] as? NSNumber)?.doubleValue,
              let pointsWide = (cursor["PointsWide"] as? NSNumber)?.doubleValue,
              let pointsHigh = (cursor["PointsHigh"] as? NSNumber)?.doubleValue,
              let representations = cursor["Representations"] as? [Data],
              let data = representations.max(by: { $0.count < $1.count }) else {
            throw ImportError.invalidCape("Cape cursor is missing required frame fields")
        }

        let framePNGs = try pngFrames(from: data, frameCount: max(frameCount, 1))
        let framesDirectory = assetBase?.appendingPathComponent("frames", isDirectory: true)
        if let framesDirectory {
            try FileManager.default.createDirectory(at: framesDirectory, withIntermediateDirectories: true)
        }
        let frames = try framePNGs.enumerated().map { index, pngData in
            let relativePath = "frames/\(role.rawValue)-\(index).png"
            if let assetBase {
                try pngData.write(to: assetBase.appendingPathComponent(relativePath), options: .atomic)
            }
            return CursorFrame(imagePath: relativePath, duration: frameDuration)
        }

        return CursorAsset(
            role: role,
            hotspot: CodablePoint(x: hotSpotX, y: hotSpotY),
            displaySize: CodableSize(width: pointsWide, height: pointsHigh),
            frames: frames
        )
    }

    private func pngFrames(from data: Data, frameCount: Int) throws -> [Data] {
        guard let source = NSBitmapImageRep(data: data), let sourceImage = source.cgImage else {
            throw ImportError.invalidCape("Unable to decode cape cursor image")
        }
        guard frameCount > 1 else {
            if let png = source.representation(using: .png, properties: [:]) {
                return [png]
            }
            throw ImportError.invalidCape("Unable to encode cape cursor image")
        }

        let frameHeight = sourceImage.height / frameCount
        guard frameHeight > 0 else {
            throw ImportError.invalidCape("Cape cursor frame count is invalid")
        }
        return try (0..<frameCount).map { index in
            let crop = CGRect(x: 0, y: index * frameHeight, width: sourceImage.width, height: frameHeight)
            guard let frameImage = sourceImage.cropping(to: crop),
                  let png = NSBitmapImageRep(cgImage: frameImage).representation(using: .png, properties: [:]) else {
                throw ImportError.invalidCape("Unable to split cape cursor frame")
            }
            return png
        }
    }

    private static func role(forCapeIdentifier identifier: String) -> SystemCursorRole? {
        switch identifier.lowercased() {
        case "com.apple.coregraphics.arrow": .arrow
        case "com.apple.coregraphics.ibeam", "com.apple.coregraphics.ibeamxor", "com.apple.cursor.26": .iBeam
        case "com.apple.coregraphics.wait", "com.apple.cursor.4": .busy
        case "com.apple.cursor.2", "com.apple.cursor.13": .pointingHand
        case "com.apple.cursor.7": .crosshair
        case "com.apple.cursor.11": .closedHand
        case "com.apple.cursor.12": .openHand
        case "com.apple.cursor.19", "com.apple.cursor.28": .resizeLeftRight
        case "com.apple.cursor.23", "com.apple.cursor.32": .resizeUpDown
        default: nil
        }
    }
}
