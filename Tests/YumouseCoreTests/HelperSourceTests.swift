import XCTest

final class HelperSourceTests: XCTestCase {
    func testApplyResetsCursorsBeforeRegisteringPayloadCursors() throws {
        let testFile = URL(fileURLWithPath: #filePath)
        let packageRoot = testFile
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let helperURL = packageRoot.appendingPathComponent("Sources/YumouseHelper/main.swift")
        let source = try String(contentsOf: helperURL, encoding: .utf8)

        let payloadApplyRange = try XCTUnwrap(source.range(of: "private func apply(_ payload: HelperPayload)"))
        let resetRange = try XCTUnwrap(source.range(of: "resetCursors(connection)", options: [], range: payloadApplyRange.lowerBound..<source.endIndex))
        let loopRange = try XCTUnwrap(source.range(of: "for cursor in payload.cursors"))
        XCTAssertLessThan(resetRange.lowerBound, loopRange.lowerBound)
    }

    func testCapeApplyExpandsOnlyCapeIdentifierAliases() throws {
        let testFile = URL(fileURLWithPath: #filePath)
        let packageRoot = testFile
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let helperURL = packageRoot.appendingPathComponent("Sources/YumouseHelper/main.swift")
        let source = try String(contentsOf: helperURL, encoding: .utf8)

        let capeApplyRange = try XCTUnwrap(source.range(of: "private func apply(_ cape: CapeDocument)"))
        let payloadApplyRange = try XCTUnwrap(source.range(of: "private func apply(_ payload: HelperPayload)"))
        let capeApplySource = source[capeApplyRange.lowerBound..<payloadApplyRange.lowerBound]

        XCTAssertTrue(capeApplySource.contains("expandedSystemIdentifiers([identifier])"))
        XCTAssertFalse(capeApplySource.contains("systemIdentifiers(forCapeIdentifier: identifier)"))
    }
}
