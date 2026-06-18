import XCTest
@testable import YumouseCore

final class WindowsRoleMapperTests: XCTestCase {
    func testMapsCommonWindowsRolesToSystemCursorRoles() {
        XCTAssertEqual(WindowsCursorRoleMapper.systemRole(forWindowsRole: "Arrow"), .arrow)
        XCTAssertEqual(WindowsCursorRoleMapper.systemRole(forWindowsRole: "Normal"), .arrow)
        XCTAssertEqual(WindowsCursorRoleMapper.systemRole(forWindowsRole: "Normal Select"), .arrow)
        XCTAssertEqual(WindowsCursorRoleMapper.systemRole(forWindowsRole: "IBeam"), .iBeam)
        XCTAssertEqual(WindowsCursorRoleMapper.systemRole(forWindowsRole: "Text"), .iBeam)
        XCTAssertEqual(WindowsCursorRoleMapper.systemRole(forWindowsRole: "Hand"), .pointingHand)
        XCTAssertEqual(WindowsCursorRoleMapper.systemRole(forWindowsRole: "Link"), .pointingHand)
        XCTAssertEqual(WindowsCursorRoleMapper.systemRole(forWindowsRole: "Wait"), .busy)
        XCTAssertEqual(WindowsCursorRoleMapper.systemRole(forWindowsRole: "Working"), .busy)
        XCTAssertEqual(WindowsCursorRoleMapper.systemRole(forWindowsRole: "SizeNS"), .resizeUpDown)
        XCTAssertEqual(WindowsCursorRoleMapper.systemRole(forWindowsRole: "Vertical"), .resizeUpDown)
        XCTAssertEqual(WindowsCursorRoleMapper.systemRole(forWindowsRole: "SizeWE"), .resizeLeftRight)
        XCTAssertEqual(WindowsCursorRoleMapper.systemRole(forWindowsRole: "Horizontal"), .resizeLeftRight)
    }
}
