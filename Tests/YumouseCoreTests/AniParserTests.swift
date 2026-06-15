import XCTest
@testable import YumouseCore

final class AniParserTests: XCTestCase {
    func testParsesAniIconChunkUsingCurParser() throws {
        let cur = CurFixture.make32BitCur(width: 2, height: 2, hotspotX: 1, hotspotY: 1)
        let ani = AniFixture.makeAni(iconData: cur, rateJiffies: 6)

        let frames = try AniParser.frames(from: ani)

        XCTAssertEqual(frames.count, 1)
        XCTAssertEqual(frames[0].duration, 0.1, accuracy: 0.0001)
        XCTAssertEqual(frames[0].hotspot, CodablePoint(x: 1, y: 1))
    }
}

enum AniFixture {
    static func makeAni(iconData: Data, rateJiffies: UInt32) -> Data {
        var body = Data()
        body.appendChunk("rate", payload: Data.uint32LE(rateJiffies))
        body.appendChunk("icon", payload: iconData)

        var data = Data()
        data.appendASCII("RIFF")
        data.appendUInt32LEForAni(UInt32(body.count + 4))
        data.appendASCII("ACON")
        data.append(body)
        return data
    }
}

private extension Data {
    static func uint32LE(_ value: UInt32) -> Data {
        var data = Data()
        data.appendUInt32LEForAni(value)
        return data
    }

    mutating func appendChunk(_ id: String, payload: Data) {
        appendASCII(id)
        appendUInt32LEForAni(UInt32(payload.count))
        append(payload)
        if payload.count % 2 == 1 { append(0) }
    }

    mutating func appendASCII(_ string: String) {
        append(contentsOf: string.utf8)
    }

    mutating func appendUInt32LEForAni(_ value: UInt32) {
        append(UInt8(value & 0xFF))
        append(UInt8((value >> 8) & 0xFF))
        append(UInt8((value >> 16) & 0xFF))
        append(UInt8((value >> 24) & 0xFF))
    }
}
