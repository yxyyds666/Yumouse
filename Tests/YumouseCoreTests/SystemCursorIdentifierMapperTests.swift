import XCTest
@testable import YumouseCore

final class SystemCursorIdentifierMapperTests: XCTestCase {
    func testMapsSystemRolesToAppleCursorIdentifiers() {
        XCTAssertEqual(SystemCursorIdentifierMapper.identifiers(for: .arrow), ["com.apple.coregraphics.Arrow", "com.apple.cursor.0", "com.apple.cursor.1", "com.apple.cursor.5"])
        XCTAssertEqual(SystemCursorIdentifierMapper.identifiers(for: .iBeam), ["com.apple.coregraphics.IBeam", "com.apple.coregraphics.IBeamXOR"])
        XCTAssertEqual(SystemCursorIdentifierMapper.identifiers(for: .pointingHand), ["com.apple.cursor.2", "com.apple.cursor.13"])
        XCTAssertEqual(SystemCursorIdentifierMapper.identifiers(for: .resizeLeftRight), ["com.apple.cursor.19", "com.apple.cursor.28"])
        XCTAssertEqual(SystemCursorIdentifierMapper.identifiers(for: .resizeUpDown), ["com.apple.cursor.23", "com.apple.cursor.32"])
        XCTAssertEqual(SystemCursorIdentifierMapper.identifiers(for: .busy), ["com.apple.coregraphics.Wait", "com.apple.cursor.4"])
    }
}
