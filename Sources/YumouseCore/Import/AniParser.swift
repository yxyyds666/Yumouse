import Foundation

public enum AniParser {
    public static func frames(from data: Data) throws -> [ParsedCursorFrame] {
        guard data.count >= 12, data.ascii(at: 0, equals: "RIFF"), data.ascii(at: 8, equals: "ACON") else {
            throw ImportError.invalidWindowsCursor("Invalid ANI file")
        }

        var duration = 1.0 / 12.0
        var frames: [ParsedCursorFrame] = []
        try appendFrames(from: data, start: 12, end: data.count, duration: &duration, frames: &frames)
        guard !frames.isEmpty else {
            throw ImportError.invalidWindowsCursor("ANI file contains no cursor frames")
        }
        return frames
    }

    private static func appendFrames(from data: Data, start: Int, end: Int, duration: inout TimeInterval, frames: inout [ParsedCursorFrame]) throws {
        var offset = start
        while offset + 8 <= end {
            let chunkSize = Int(data.readUInt32LE(at: offset + 4))
            let chunkDataOffset = offset + 8
            guard chunkSize <= end - chunkDataOffset else { break }

            if data.ascii(at: offset, equals: "rate"), chunkSize >= 4 {
                duration = Double(data.readUInt32LE(at: chunkDataOffset)) / 60.0
            } else if data.ascii(at: offset, equals: "icon") {
                let curData = data.subdata(in: chunkDataOffset..<(chunkDataOffset + chunkSize))
                let iconFrames = try CurParser.frames(from: curData).map {
                    ParsedCursorFrame(pngData: $0.pngData, hotspot: $0.hotspot, displaySize: $0.displaySize, duration: duration)
                }
                frames.append(contentsOf: iconFrames)
            } else if data.ascii(at: offset, equals: "LIST"), chunkSize >= 4 {
                try appendFrames(from: data, start: chunkDataOffset + 4, end: chunkDataOffset + chunkSize, duration: &duration, frames: &frames)
            }

            offset = chunkDataOffset + chunkSize + (chunkSize % 2)
        }
    }
}

private extension Data {
    func ascii(at offset: Int, equals string: String) -> Bool {
        guard offset + string.utf8.count <= count else { return false }
        return zip(self[offset..<(offset + string.utf8.count)], string.utf8).allSatisfy { $0 == $1 }
    }

    func readUInt32LE(at offset: Int) -> UInt32 {
        UInt32(self[offset]) |
            (UInt32(self[offset + 1]) << 8) |
            (UInt32(self[offset + 2]) << 16) |
            (UInt32(self[offset + 3]) << 24)
    }
}
