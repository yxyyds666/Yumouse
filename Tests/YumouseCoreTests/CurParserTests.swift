import XCTest
import AppKit
@testable import YumouseCore

final class CurParserTests: XCTestCase {
    func testParsesMinimal32BitCurFrame() throws {
        let data = CurFixture.make32BitCur(width: 2, height: 2, hotspotX: 1, hotspotY: 1)

        let frames = try CurParser.frames(from: data)

        XCTAssertEqual(frames.count, 1)
        XCTAssertEqual(frames[0].hotspot, CodablePoint(x: 1, y: 1))
        XCTAssertEqual(frames[0].displaySize, CodableSize(width: 2, height: 2))
        XCTAssertFalse(frames[0].pngData.isEmpty)
    }

    func testParses8BitPaletteCurAsOpaquePixels() throws {
        let data = CurFixture.make8BitCur(width: 2, height: 2, hotspotX: 0, hotspotY: 0)

        let frames = try CurParser.frames(from: data)
        let bitmap = NSBitmapImageRep(data: frames[0].pngData)

        XCTAssertEqual(frames[0].displaySize, CodableSize(width: 2, height: 2))
        XCTAssertEqual(bitmap?.colorAt(x: 0, y: 0)?.alphaComponent, 1.0)
    }
}

enum CurFixture {
    static func make32BitCur(width: UInt8, height: UInt8, hotspotX: UInt16, hotspotY: UInt16) -> Data {
        make32BitCur(width: width, height: height, hotspotX: hotspotX, hotspotY: hotspotY, bgra: [0x00, 0x00, 0xFF, 0xFF])
    }

    static func make32BitCur(width: UInt8, height: UInt8, hotspotX: UInt16, hotspotY: UInt16, bgra: [UInt8]) -> Data {
        var data = Data()
        data.appendUInt16LE(0)
        data.appendUInt16LE(2)
        data.appendUInt16LE(1)

        let imageOffset: UInt32 = 6 + 16
        let actualWidth = UInt32(width)
        let actualHeight = UInt32(height)
        let xorSize = actualWidth * actualHeight * 4
        let andRowBytes = ((actualWidth + 31) / 32) * 4
        let andSize = andRowBytes * actualHeight
        let imageSize: UInt32 = 40 + xorSize + andSize

        data.append(width)
        data.append(height)
        data.append(0)
        data.append(0)
        data.appendUInt16LE(hotspotX)
        data.appendUInt16LE(hotspotY)
        data.appendUInt32LE(imageSize)
        data.appendUInt32LE(imageOffset)

        data.appendUInt32LE(40)
        data.appendInt32LE(Int32(actualWidth))
        data.appendInt32LE(Int32(actualHeight * 2))
        data.appendUInt16LE(1)
        data.appendUInt16LE(32)
        data.appendUInt32LE(0)
        data.appendUInt32LE(xorSize + andSize)
        data.appendInt32LE(0)
        data.appendInt32LE(0)
        data.appendUInt32LE(0)
        data.appendUInt32LE(0)

        for _ in 0..<actualHeight {
            for _ in 0..<actualWidth {
                data.append(contentsOf: bgra)
            }
        }

        data.append(Data(repeating: 0, count: Int(andSize)))
        return data
    }

    static func make8BitCur(width: UInt8, height: UInt8, hotspotX: UInt16, hotspotY: UInt16) -> Data {
        var data = Data()
        data.appendUInt16LE(0)
        data.appendUInt16LE(2)
        data.appendUInt16LE(1)

        let imageOffset: UInt32 = 6 + 16
        let actualWidth = UInt32(width)
        let actualHeight = UInt32(height)
        let xorRowBytes = ((actualWidth * 8 + 31) / 32) * 4
        let xorSize = xorRowBytes * actualHeight
        let andRowBytes = ((actualWidth + 31) / 32) * 4
        let andSize = andRowBytes * actualHeight
        let paletteSize: UInt32 = 256 * 4
        let imageSize: UInt32 = 40 + paletteSize + xorSize + andSize

        data.append(width)
        data.append(height)
        data.append(0)
        data.append(0)
        data.appendUInt16LE(hotspotX)
        data.appendUInt16LE(hotspotY)
        data.appendUInt32LE(imageSize)
        data.appendUInt32LE(imageOffset)

        data.appendUInt32LE(40)
        data.appendInt32LE(Int32(actualWidth))
        data.appendInt32LE(Int32(actualHeight * 2))
        data.appendUInt16LE(1)
        data.appendUInt16LE(8)
        data.appendUInt32LE(0)
        data.appendUInt32LE(xorSize + andSize)
        data.appendInt32LE(0)
        data.appendInt32LE(0)
        data.appendUInt32LE(0)
        data.appendUInt32LE(0)

        data.append(contentsOf: [0x00, 0x00, 0xFF, 0x00])
        data.append(Data(repeating: 0, count: Int(paletteSize) - 4))
        for _ in 0..<actualHeight {
            data.append(Data(repeating: 0, count: Int(xorRowBytes)))
        }
        data.append(Data(repeating: 0, count: Int(andSize)))
        return data
    }
}

private extension Data {
    mutating func appendUInt16LE(_ value: UInt16) {
        append(UInt8(value & 0xFF))
        append(UInt8((value >> 8) & 0xFF))
    }

    mutating func appendUInt32LE(_ value: UInt32) {
        append(UInt8(value & 0xFF))
        append(UInt8((value >> 8) & 0xFF))
        append(UInt8((value >> 16) & 0xFF))
        append(UInt8((value >> 24) & 0xFF))
    }

    mutating func appendInt32LE(_ value: Int32) {
        appendUInt32LE(UInt32(bitPattern: value))
    }
}
