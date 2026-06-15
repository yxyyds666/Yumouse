import Foundation

public enum InfCursorThemeParser {
    public static func cursorRoleToFilenameMap(infURL: URL) throws -> [String: String] {
        let data = try Data(contentsOf: infURL)
        guard let content = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .windowsCP1252) else {
            throw ImportError.invalidWindowsCursor("Unable to decode INF file")
        }

        let sections = sections(from: content)
        let variables = variables(from: sections["Strings"] ?? [])
        var addRegSections: [String] = []

        for line in sections["DefaultInstall"] ?? [] {
            let parts = line.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            if parts.count == 2, parts[0].caseInsensitiveCompare("AddReg") == .orderedSame {
                addRegSections.append(contentsOf: parts[1].split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) })
            }
        }

        for fallback in ["Wreg", "Scheme.Reg", "AddReg", "Registry"] where sections[fallback] != nil && !addRegSections.contains(fallback) {
            addRegSections.append(fallback)
        }

        var mapping: [String: String] = [:]
        for section in addRegSections {
            for line in sections[section] ?? [] {
                let components = csvComponents(line)
                guard components.count >= 5 else { continue }
                let role = components[2].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                let value = expandVariables(in: components[4], variables: variables)
                let filename = filenameFromPath(value.replacingOccurrences(of: "\\", with: "/"))
                let ext = (filename as NSString).pathExtension.lowercased()
                if ext == "cur" || ext == "ani" {
                    mapping[role] = filename
                }
            }
        }

        if mapping.isEmpty {
            for (key, value) in variables {
                let filename = filenameFromPath(value.replacingOccurrences(of: "\\", with: "/"))
                let ext = (filename as NSString).pathExtension.lowercased()
                if (ext == "cur" || ext == "ani"), WindowsCursorRoleMapper.systemRole(forWindowsRole: key) != nil {
                    mapping[key.lowercased()] = filename
                }
            }
        }

        return mapping
    }

    private static func sections(from content: String) -> [String: [String]] {
        var result: [String: [String]] = [:]
        var current: String?
        for rawLine in content.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty, !line.hasPrefix(";") else { continue }
            if line.hasPrefix("["), line.hasSuffix("]") {
                current = String(line.dropFirst().dropLast())
                result[current!, default: []] = []
            } else if let current {
                result[current, default: []].append(rawLine)
            }
        }
        return result
    }

    private static func variables(from lines: [String]) -> [String: String] {
        var result: [String: String] = [:]
        for line in lines {
            let parts = line.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            if parts.count == 2 {
                result[parts[0]] = unquoted(parts[1])
            }
        }
        return result
    }

    private static func csvComponents(_ line: String) -> [String] {
        var components: [String] = []
        var current = ""
        var inQuotes = false
        for character in line {
            if character == "\"" {
                inQuotes.toggle()
            } else if character == ",", !inQuotes {
                components.append(unquoted(current))
                current = ""
            } else {
                current.append(character)
            }
        }
        components.append(unquoted(current))
        return components
    }

    private static func expandVariables(in value: String, variables: [String: String]) -> String {
        var result = unquoted(value)
        for (key, variable) in variables {
            result = result.replacingOccurrences(of: "%\(key)%", with: variable, options: .caseInsensitive)
            result = result.replacingOccurrences(of: "%\(key)", with: variable, options: .caseInsensitive)
        }
        return result
    }

    private static func filenameFromPath(_ path: String) -> String {
        URL(fileURLWithPath: path).lastPathComponent
    }

    private static func unquoted(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("\""), trimmed.hasSuffix("\""), trimmed.count >= 2 {
            return String(trimmed.dropFirst().dropLast())
        }
        return trimmed
    }
}
