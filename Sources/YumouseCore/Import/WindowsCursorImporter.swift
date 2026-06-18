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

    private func priority(forWindowsRole roleName: String, systemRole: SystemCursorRole) -> Int {
        let normalized = roleName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let orderedRoles: [String]
        switch systemRole {
        case .arrow:
            orderedRoles = ["arrow", "normal", "normal select", "uparrow", "alternate"]
        case .pointingHand:
            orderedRoles = ["hand", "link", "link select", "help", "handwriting", "person", "pin"]
        case .busy:
            orderedRoles = ["wait", "busy", "appstarting", "working", "working in background", "no", "unavailable"]
        case .crosshair:
            orderedRoles = ["crosshair", "precision", "precision select", "precisionhair"]
        case .iBeam:
            orderedRoles = ["ibeam", "text", "text select"]
        case .openHand:
            orderedRoles = ["sizeall", "move"]
        case .closedHand:
            orderedRoles = []
        case .resizeLeftRight:
            orderedRoles = ["sizewe", "horizontal", "horizontal resize", "sizenwse", "diagonal1", "sizenesw", "diagonal2"]
        case .resizeUpDown:
            orderedRoles = ["sizens", "vertical", "vertical resize"]
        }
        return orderedRoles.firstIndex(of: normalized) ?? Int.max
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
            let windowsRole = url.deletingPathExtension().lastPathComponent
            let (asset, warnings) = try cursorAsset(frames: frames, role: role, assetRoot: assetBase)
            let cursorSet = CursorSet(
                id: id,
                name: url.deletingPathExtension().lastPathComponent,
                source: .singleCursor(originalPath: url.path),
                cursors: [role: asset]
            )
            let xms = XMSDocumentBuilder.document(name: windowsRole, entries: [(windowsRole: windowsRole, frames: frames)])
            return ImportResult(cursorSet: cursorSet, xmsDocument: xms, warnings: warnings)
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
            let windowsRole = url.deletingPathExtension().lastPathComponent
            let (asset, warnings) = try cursorAsset(frames: frames, role: role, assetRoot: assetBase)
            let cursorSet = CursorSet(
                id: id,
                name: url.deletingPathExtension().lastPathComponent,
                source: .singleCursor(originalPath: url.path),
                cursors: [role: asset]
            )
            let xms = XMSDocumentBuilder.document(name: windowsRole, entries: [(windowsRole: windowsRole, frames: frames)])
            return ImportResult(cursorSet: cursorSet, xmsDocument: xms, warnings: warnings)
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
            for infURL in infURLs {
                do {
                    let mapping = try InfCursorThemeParser.cursorRoleToFilenameMap(infURL: infURL)
                    if mapping.count > roleMapping.count {
                        roleMapping = mapping
                    }
                } catch {
                    // Fall through to filename-based scan if no INF is usable.
                }
            }

            let cursorFiles = contents.filter { ["cur", "ani"].contains($0.pathExtension.lowercased()) }
            for fileURL in cursorFiles {
                let name = fileURL.deletingPathExtension().lastPathComponent
                guard WindowsCursorRoleMapper.systemRole(forWindowsRole: name) != nil else { continue }
                if roleMapping[name.lowercased()] == nil {
                    roleMapping[name.lowercased()] = fileURL.lastPathComponent
                }
            }

            var cursors: [SystemCursorRole: CursorAsset] = [:]
            var selectedWindowsRoles: [SystemCursorRole: String] = [:]
            var capeEntries: [(windowsRole: String, frames: [ParsedCursorFrame])] = []
            var warnings: [ImportWarning] = []
            for (roleName, filename) in roleMapping {
                guard let role = WindowsCursorRoleMapper.systemRole(forWindowsRole: roleName) else { continue }
                if let existingRoleName = selectedWindowsRoles[role], priority(forWindowsRole: roleName, systemRole: role) >= priority(forWindowsRole: existingRoleName, systemRole: role) {
                    continue
                }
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
                    capeEntries.append((windowsRole: roleName, frames: frames))
                    let (asset, assetWarnings) = try cursorAsset(frames: frames, role: role, assetRoot: assetBase)
                    cursors[role] = asset
                    selectedWindowsRoles[role] = roleName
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
            let capeDocument = CapeDocumentBuilder.document(name: url.lastPathComponent, entries: capeEntries)
            let xmsDocument = XMSDocumentBuilder.document(name: url.lastPathComponent, entries: capeEntries)
            return ImportResult(cursorSet: cursorSet, capeDocument: capeDocument, xmsDocument: xmsDocument, warnings: warnings)
        } catch {
            return ImportResult(cursorSet: nil, errors: [.invalidWindowsCursor(error.localizedDescription)])
        }
    }
}
