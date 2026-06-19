import Foundation

public enum CapeCursorIdentifierMapper {
    public static func identifier(forWindowsRole role: String) -> String? {
        mapping[normalize(role)]
    }

    public static func priority(forWindowsRole role: String) -> Int {
        priorityOrder.firstIndex(of: normalize(role)) ?? Int.max
    }

    private static func normalize(_ role: String) -> String {
        role.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private static let mapping: [String: String] = [
        "arrow": "com.apple.coregraphics.Arrow",
        "normal": "com.apple.coregraphics.Arrow",
        "normal select": "com.apple.coregraphics.Arrow",
        "uparrow": "com.apple.coregraphics.Arrow",
        "alternate": "com.apple.coregraphics.Arrow",
        "ibeam": "com.apple.coregraphics.IBeam",
        "text": "com.apple.coregraphics.IBeam",
        "text select": "com.apple.coregraphics.IBeam",
        "wait": "com.apple.coregraphics.Wait",
        "busy": "com.apple.coregraphics.Wait",
        "appstarting": "com.apple.coregraphics.Wait",
        "working": "com.apple.coregraphics.Wait",
        "working in background": "com.apple.coregraphics.Wait",
        "hand": "com.apple.cursor.2",
        "link": "com.apple.cursor.2",
        "link select": "com.apple.cursor.2",
        "help": "com.apple.cursor.40",
        "crosshair": "com.apple.cursor.7",
        "precision": "com.apple.cursor.7",
        "precision select": "com.apple.cursor.7",
        "precisionhair": "com.apple.cursor.7",
        "sizeall": "com.apple.cursor.12",
        "move": "com.apple.cursor.12",
        "sizewe": "com.apple.cursor.19",
        "horizontal": "com.apple.cursor.19",
        "horizontal resize": "com.apple.cursor.19",
        "sizens": "com.apple.cursor.23",
        "vertical": "com.apple.cursor.23",
        "vertical resize": "com.apple.cursor.23",
        "no": "com.apple.cursor.3",
        "unavailable": "com.apple.cursor.3"
    ]

    private static let priorityOrder: [String] = [
        "arrow", "normal", "normal select", "uparrow", "alternate",
        "ibeam", "text", "text select",
        "wait", "busy", "appstarting", "working", "working in background", "no", "unavailable",
        "hand", "link", "link select", "help", "handwriting", "person", "pin",
        "crosshair", "precision", "precision select", "precisionhair",
        "sizeall", "move",
        "sizewe", "horizontal", "horizontal resize",
        "sizens", "vertical", "vertical resize"
    ]
}
