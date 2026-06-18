import Foundation

public enum SystemCursorIdentifierMapper {
    public static func identifiers(for role: SystemCursorRole) -> [String] {
        switch role {
        case .arrow:
            ["com.apple.coregraphics.Arrow", "com.apple.cursor.0", "com.apple.cursor.1", "com.apple.cursor.5"]
        case .iBeam:
            ["com.apple.coregraphics.IBeam", "com.apple.coregraphics.IBeamXOR"]
        case .pointingHand:
            ["com.apple.cursor.2", "com.apple.cursor.13"]
        case .crosshair:
            ["com.apple.cursor.7"]
        case .closedHand:
            ["com.apple.cursor.11"]
        case .openHand:
            ["com.apple.cursor.12"]
        case .resizeLeftRight:
            ["com.apple.cursor.19", "com.apple.cursor.28"]
        case .resizeUpDown:
            ["com.apple.cursor.23", "com.apple.cursor.32"]
        case .busy:
            ["com.apple.coregraphics.Wait", "com.apple.cursor.4"]
        }
    }
}
