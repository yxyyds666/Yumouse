import Foundation

public struct WindowsCursorImporter: Sendable {
    public init() {}

    public func importCursorTheme(at url: URL, assetRootDirectory: URL? = nil) -> ImportResult {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return ImportResult(cursorSet: nil, errors: [.fileNotFound(url.path)])
        }

        let ext = url.pathExtension.lowercased()
        switch ext {
        case "cur":
            return importCur(url: url, assetRoot: assetRootDirectory)
        case "ani":
            return importAni(url: url, assetRoot: assetRootDirectory)
        default:
            var isDir: ObjCBool = false
            guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue else {
                return ImportResult(cursorSet: nil, errors: [.unsupportedFileType(ext)])
            }
            return importThemeDirectory(url: url, assetRoot: assetRootDirectory)
        }
    }

    private func role(for url: URL) -> SystemCursorRole {
        let name = url.deletingPathExtension().lastPathComponent
        return WindowsCursorRoleMapper.systemRole(forWindowsRole: name) ?? .arrow
    }

    private func cursorAsset(frames: [ParsedCursorFrame], role: SystemCursorRole, assetRoot: URL?) throws -> (CursorAsset, [ImportWarning]) {
        let warnings: [ImportWarning] = []
        let framesDirectory = assetRoot?.appendingPathComponent("frames", isDirectory: true)
        if let framesDirectory {
            try FileManager.default.createDirectory(at: framesDirectory, withIntermediateDirectories: true)
        }
        let cursorFrames = try frames.enumerated().map { index, frame in
            let relativePath = "frames/\(role.rawValue)-\(index).png"
            if let assetRoot {
                let dest = assetRoot.appendingPathComponent(relativePath)
                try frame.pngData.write(to: dest, options: .atomic)
            }
            return CursorFrame(imagePath: relativePath, duration: frame.duration)
        }
        let hotspot = frames.first?.hotspot ?? CodablePoint(x: 0, y: 0)
        let displaySize = frames.first?.displaySize ?? CodableSize(width: 32, height: 32)
        return (CursorAsset(role: role, hotspot: hotspot, displaySize: displaySize, frames: cursorFrames), warnings)
    }

    private func importCur(url: URL, assetRoot: URL?) -> ImportResult {
        do {
            let data = try Data(contentsOf: url)
            let frames = try CurParser.frames(from: data)
            let id = UUID()
            let assetBase = assetRoot?.appendingPathComponent(id.uuidString, isDirectory: true)
            let role = self.role(for: url)
            let (asset, warnings) = try cursorAsset(frames: frames, role: role, assetRoot: assetBase)
            let cursorSet = CursorSet(
                id: id,
                name: url.deletingPathExtension().lastPathComponent,
                source: .singleCursor(originalPath: url.path),
                cursors: [role: asset]
            )
            return ImportResult(cursorSet: cursorSet, warnings: warnings)
        } catch let error as ImportError {
            return ImportResult(cursorSet: nil, errors: [error])
        } catch {
            return ImportResult(cursorSet: nil, errors: [.invalidWindowsCursor(error.localizedDescription)])
        }
    }

    private func importAni(url: URL, assetRoot: URL?) -> ImportResult {
        do {
            let data = try Data(contentsOf: url)
            let frames = try AniParser.frames(from: data)
            let id = UUID()
            let assetBase = assetRoot?.appendingPathComponent(id.uuidString, isDirectory: true)
            let role = self.role(for: url)
            let (asset, warnings) = try cursorAsset(frames: frames, role: role, assetRoot: assetBase)
            let cursorSet = CursorSet(
                id: id,
                name: url.deletingPathExtension().lastPathComponent,
                source: .singleCursor(originalPath: url.path),
                cursors: [role: asset]
            )
            return ImportResult(cursorSet: cursorSet, warnings: warnings)
        } catch let error as ImportError {
            return ImportResult(cursorSet: nil, errors: [error])
        } catch {
            return ImportResult(cursorSet: nil, errors: [.invalidWindowsCursor(error.localizedDescription)])
        }
    }

    private func importThemeDirectory(url: URL, assetRoot: URL?) -> ImportResult {
        do {
            let id = UUID()
            let assetBase = assetRoot?.appendingPathComponent(id.uuidString, isDirectory: true)
            let contents = try FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)
            let infURLs = contents.filter { $0.pathExtension.lowercased() == "inf" }

            var roleMapping: [String: String] = [:]
            if let infURL = infURLs.first {
                do {
                    roleMapping = try InfCursorThemeParser.cursorRoleToFilenameMap(infURL: infURL)
                } catch {
                    // Fall through to filename-based scan
                }
            }

            if roleMapping.isEmpty {
                let cursorFiles = contents.filter { ["cur", "ani"].contains($0.pathExtension.lowercased()) }
                for fileURL in cursorFiles {
                    let name = fileURL.deletingPathExtension().lastPathComponent
                    if WindowsCursorRoleMapper.systemRole(forWindowsRole: name) != nil {
                        roleMapping[name.lowercased()] = fileURL.lastPathComponent
                    }
                }
            }

            var cursors: [SystemCursorRole: CursorAsset] = [:]
            var warnings: [ImportWarning] = []
            for (roleName, filename) in roleMapping {
                guard let role = WindowsCursorRoleMapper.systemRole(forWindowsRole: roleName) else { continue }
                let fileURL = url.appendingPathComponent(filename)
                guard FileManager.default.fileExists(atPath: fileURL.path) else {
                    warnings.append(.skippedRole("\(roleName): file '\(filename)' not found"))
                    continue
                }
                do {
                    let data = try Data(contentsOf: fileURL)
                    let frames: [ParsedCursorFrame]
                    if fileURL.pathExtension.lowercased() == "ani" {
                        frames = try AniParser.frames(from: data)
                    } else {
                        frames = try CurParser.frames(from: data)
                    }
                    let (asset, assetWarnings) = try cursorAsset(frames: frames, role: role, assetRoot: assetBase)
                    cursors[role] = asset
                    warnings.append(contentsOf: assetWarnings)
                } catch {
                    warnings.append(.skippedRole("\(roleName): \(error.localizedDescription)"))
                }
            }

            let cursorSet = CursorSet(
                id: id,
                name: url.lastPathComponent,
                source: .windowsTheme(originalPath: url.path),
                cursors: cursors
            )
            return ImportResult(cursorSet: cursorSet, warnings: warnings)
        } catch {
            return ImportResult(cursorSet: nil, errors: [.invalidWindowsCursor(error.localizedDescription)])
        }
    }
}
