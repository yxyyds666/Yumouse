import XCTest
@testable import YumouseCore

final class HelperClientTests: XCTestCase {
    func testCompiledPayloadContainsCursorRoles() throws {
        let cursorSet = CursorSet(
            name: "Payload",
            source: .yumouse,
            cursors: [
                .arrow: CursorAsset(
                    role: .arrow,
                    hotspot: CodablePoint(x: 1, y: 2),
                    displaySize: CodableSize(width: 32, height: 32),
                    frames: [CursorFrame(imagePath: "frames/arrow-0.png", duration: 0.1)]
                )
            ]
        )

        let root = URL(fileURLWithPath: "/tmp/YumousePayload")
        let payload = try HelperPayload(cursorSet: cursorSet, assetDirectory: root)

        XCTAssertEqual(payload.cursorSetName, "Payload")
        XCTAssertEqual(payload.assetDirectoryPath, root.path)
        XCTAssertEqual(payload.cursors.map(\.role), [.arrow])
    }

    func testMockHelperClientRecordsCapeApplyPath() async throws {
        let client = MockHelperClient()
        let capeURL = URL(fileURLWithPath: "/tmp/example.cape")

        try await client.applyCape(at: capeURL)
        try await client.restoreDefaults()

        let events = await client.events
        XCTAssertEqual(events, [.applyCape(capeURL.path), .restore])
    }

    func testProcessHelperClientReportsFailingHelperStatus() async throws {
        let client = ProcessHelperClient(executableURL: URL(fileURLWithPath: "/usr/bin/false"))
        let capeURL = URL(fileURLWithPath: "/tmp/fail.cape")

        do {
            try await client.applyCape(at: capeURL)
            XCTFail("Expected helper failure")
        } catch let error as HelperExecutionError {
            guard case .failed(let command, let status, _) = error else {
                return XCTFail("Expected failed helper error, got \(error)")
            }
            XCTAssertEqual(command, "apply-cape")
            XCTAssertNotEqual(status, 0)
        }
    }
}
