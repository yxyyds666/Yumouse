import Foundation

public enum WindowsCursorRoleMapper {
    public static func systemRole(forWindowsRole role: String) -> SystemCursorRole? {
        let normalized = role.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return roleMap[normalized]
    }

    private static let roleMap: [String: SystemCursorRole] = [
        "arrow": .arrow,
        "normal": .arrow,
        "normal select": .arrow,
        "help": .pointingHand,
        "appstarting": .busy,
        "wait": .busy,
        "working": .busy,
        "working in background": .busy,
        "busy": .busy,
        "crosshair": .crosshair,
        "precision": .crosshair,
        "precision select": .crosshair,
        "precisionhair": .crosshair,
        "ibeam": .iBeam,
        "text": .iBeam,
        "text select": .iBeam,
        "no": .busy,
        "unavailable": .busy,
        "sizeall": .openHand,
        "move": .openHand,
        "sizens": .resizeUpDown,
        "vertical": .resizeUpDown,
        "vertical resize": .resizeUpDown,
        "sizewe": .resizeLeftRight,
        "horizontal": .resizeLeftRight,
        "horizontal resize": .resizeLeftRight,
        "sizenwse": .resizeLeftRight,
        "diagonal1": .resizeLeftRight,
        "sizenesw": .resizeLeftRight,
        "diagonal2": .resizeLeftRight,
        "uparrow": .arrow,
        "alternate": .arrow,
        "hand": .pointingHand,
        "link": .pointingHand,
        "link select": .pointingHand,
        "handwriting": .pointingHand,
        "person": .pointingHand,
        "pin": .pointingHand
    ]
}
