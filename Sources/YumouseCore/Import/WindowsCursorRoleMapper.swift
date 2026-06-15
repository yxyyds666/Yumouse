import Foundation

public enum WindowsCursorRoleMapper {
    public static func systemRole(forWindowsRole role: String) -> SystemCursorRole? {
        let normalized = role.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return roleMap[normalized]
    }

    private static let roleMap: [String: SystemCursorRole] = [
        "arrow": .arrow,
        "help": .pointingHand,
        "appstarting": .busy,
        "wait": .busy,
        "crosshair": .crosshair,
        "ibeam": .iBeam,
        "no": .busy,
        "sizeall": .openHand,
        "sizens": .resizeUpDown,
        "sizewe": .resizeLeftRight,
        "sizenwse": .resizeLeftRight,
        "sizenesw": .resizeLeftRight,
        "uparrow": .arrow,
        "hand": .pointingHand
    ]
}
