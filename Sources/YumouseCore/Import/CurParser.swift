import AppKit
import Foundation

public struct ParsedCursorFrame: Equatable, Sendable {
    public var pngData: Data
    public var hotspot: CodablePoint
    public var displaySize: CodableSize
    public var duration: TimeInterval

    public init(pngData: Data, hotspot: CodablePoint, displaySize: CodableSize, duration: TimeInterval = 1.0) {
        self.pngData = pngData
        self.hotspot = hotspot
        self.displaySize = displaySize
        self.duration = duration
    }
}

public enum CurParser {
    public static func frames(from data: Data) throws -> [ParsedCursorFrame] {
        guard data.count >= 6 else { throw ImportError.invalidWindowsCursor("Invalid CUR header") }
        guard data.readUInt16LE(at: 0) == 0, data.readUInt16LE(at: 2) == 2 else {
            throw ImportError.invalidWindowsCursor("Invalid CUR file")
        }

        let count = Int(data.readUInt16LE(at: 4))
        guard count > 0, data.count >= 6 + count * 16 else {
            throw ImportError.invalidWindowsCursor("CUR file contains no images")
        }

        var selectedOffset = 6
        var selectedArea = 0
        var nominalWidth = 0
        var nominalHeight = 0
        for index in 0..<count {
            let entryOffset = 6 + index * 16
            let rawWidth = Int(data[entryOffset])
            let rawHeight = Int(data[entryOffset + 1])
            let width = rawWidth == 0 ? 256 : rawWidth
            let height = rawHeight == 0 ? 256 : rawHeight
            let area = width * height
            if area > selectedArea {
                selectedOffset = entryOffset
                selectedArea = area
                nominalWidth = width
                nominalHeight = height
            }
        }

        let hotspotX = data.readUInt16LE(at: selectedOffset + 4)
        let hotspotY = data.readUInt16LE(at: selectedOffset + 6)
        let bytesInResource = Int(data.readUInt32LE(at: selectedOffset + 8))
        let imageOffset = Int(data.readUInt32LE(at: selectedOffset + 12))
        guard bytesInResource > 0, imageOffset >= 0, imageOffset + bytesInResource <= data.count else {
            throw ImportError.invalidWindowsCursor("CUR image data is out of bounds")
        }

        let imageData = data.subdata(in: imageOffset..<(imageOffset + bytesInResource))
        let pngData = try decodeBMPBackedCursorImage(imageData)
        return [ParsedCursorFrame(
            pngData: pngData,
            hotspot: CodablePoint(x: Double(hotspotX), y: Double(hotspotY)),
            displaySize: CodableSize(width: Double(nominalWidth), height: Double(nominalHeight))
        )]
    }

    private static func decodeBMPBackedCursorImage(_ data: Data) throws -> Data {
        guard data.count >= 40 else { throw ImportError.invalidWindowsCursor("ICON data too small") }

        let headerSize = Int(data.readUInt32LE(at: 0))
        guard headerSize >= 40, headerSize <= data.count else {
            throw ImportError.invalidWindowsCursor("Invalid BMP header in CUR data")
        }

        let bmpWidth = Int(data.readInt32LE(at: 4))
        let bmpHeight = Int(data.readInt32LE(at: 8))
        let planes = data.readUInt16LE(at: 12)
        let bitCount = Int(data.readUInt16LE(at: 14))
        guard bmpWidth > 0, bmpHeight > 0, bmpHeight % 2 == 0, planes == 1 else {
            throw ImportError.invalidWindowsCursor("Invalid BMP dimensions in CUR data")
        }
        guard bitCount == 32 || bitCount == 24 || bitCount == 8 else {
            throw ImportError.invalidWindowsCursor("Unsupported CUR bit depth")
        }

        let width = bmpWidth
        let height = bmpHeight / 2
        let xorRowBytes = ((width * bitCount + 31) / 32) * 4
        let xorSize = xorRowBytes * height
        let andRowBytes = ((width + 31) / 32) * 4
        let andSize = andRowBytes * height
        let paletteSize = bitCount == 8 ? 256 * 4 : 0
        let paletteOffset = headerSize
        let pixelOffset = headerSize + paletteSize
        let andOffset = pixelOffset + xorSize
        guard andOffset + andSize <= data.count else {
            throw ImportError.invalidWindowsCursor("CUR image data truncated")
        }

        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: width,
            pixelsHigh: height,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: width * 4,
            bitsPerPixel: 32
        ), let pixelData = rep.bitmapData else {
            throw ImportError.invalidWindowsCursor("Unable to create bitmap for CUR data")
        }

        for y in 0..<height {
            let srcRowOffset = pixelOffset + (height - 1 - y) * xorRowBytes
            let dstRowOffset = y * width * 4
            for x in 0..<width {
                let dst = dstRowOffset + x * 4
                if bitCount == 32 {
                    let src = srcRowOffset + x * 4
                    pixelData[dst + 0] = data[src + 2]
                    pixelData[dst + 1] = data[src + 1]
                    pixelData[dst + 2] = data[src + 0]
                    pixelData[dst + 3] = data[src + 3]
                } else if bitCount == 24 {
                    let src = srcRowOffset + x * 3
                    pixelData[dst + 0] = data[src + 2]
                    pixelData[dst + 1] = data[src + 1]
                    pixelData[dst + 2] = data[src + 0]
                    pixelData[dst + 3] = 255
                } else {
                    let paletteIndex = Int(data[srcRowOffset + x])
                    let paletteEntry = paletteOffset + paletteIndex * 4
                    pixelData[dst + 0] = data[paletteEntry + 2]
                    pixelData[dst + 1] = data[paletteEntry + 1]
                    pixelData[dst + 2] = data[paletteEntry + 0]
                    pixelData[dst + 3] = 255
                }
            }
        }

        for y in 0..<height {
            let andRowOffset = andOffset + (height - 1 - y) * andRowBytes
            let dstRowOffset = y * width * 4
            for x in 0..<width {
                let byteIndex = andRowOffset + x / 8
                let bitIndex = 7 - (x % 8)
                if ((data[byteIndex] >> UInt8(bitIndex)) & 1) == 1 {
                    pixelData[dstRowOffset + x * 4 + 3] = 0
                }
            }
        }

        guard let pngData = rep.representation(using: .png, properties: [:]) else {
            throw ImportError.invalidWindowsCursor("Unable to encode PNG")
        }
        return pngData
    }
}

private extension Data {
    func readUInt16LE(at offset: Int) -> UInt16 {
        UInt16(self[offset]) | (UInt16(self[offset + 1]) << 8)
    }

    func readUInt32LE(at offset: Int) -> UInt32 {
        UInt32(self[offset]) |
            (UInt32(self[offset + 1]) << 8) |
            (UInt32(self[offset + 2]) << 16) |
            (UInt32(self[offset + 3]) << 24)
    }

    func readInt32LE(at offset: Int) -> Int32 {
        Int32(bitPattern: readUInt32LE(at: offset))
    }
}
