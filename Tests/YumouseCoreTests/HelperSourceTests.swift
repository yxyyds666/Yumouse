import XCTest

/// Source-level regression guards on the helper's apply flow: it must prepare
/// (reset + backup) before registering, and fan out Arrow/IBeam to their alias
/// slots via the bridge (the mechanism that changes the main arrow on macOS 26).
final class HelperSourceTests: XCTestCase {
    private func helperSource() throws -> String {
        let packageRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let helperURL = packageRoot.appendingPathComponent("Sources/YumouseHelper/main.swift")
        return try String(contentsOf: helperURL, encoding: .utf8)
    }

    func testPreparesCursorsBeforeRegistering() throws {
        let source = try helperSource()
        let applyRange = try XCTUnwrap(source.range(of: "private func apply(_ document: XMSDocument)"))
        let prepareRange = try XCTUnwrap(source.range(of: "YumouseCGSPrepareForApply()", range: applyRange.lowerBound..<source.endIndex))
        let loopRange = try XCTUnwrap(source.range(of: "for (identifier, cursor) in document.cursors", range: applyRange.lowerBound..<source.endIndex))
        XCTAssertLessThan(prepareRange.lowerBound, loopRange.lowerBound)
    }

    func testRegistersViaAliasFanout() throws {
        let source = try helperSource()
        XCTAssertTrue(source.contains("aliases(for: identifier)"))
        XCTAssertTrue(source.contains("YumouseCGSCursorAliasesForIdentifier"))
    }

    func testSupportsXMSAndCapeApplyCommands() throws {
        let source = try helperSource()
        XCTAssertTrue(source.contains("case \"apply-xms\""))
        XCTAssertTrue(source.contains("case \"apply-cape\""))
        XCTAssertTrue(source.contains("case \"restore\""))
    }
}
