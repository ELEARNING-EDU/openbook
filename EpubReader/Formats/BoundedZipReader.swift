import Compression
import Foundation
import zlib

/// File-backed ZIP index for comics; never retains the complete archive in RAM.
final class BoundedZipReader {
    struct Entry {
        let name: String
        let offset: Int
        let compressed: Int
        let size: Int
        let method: Int
        let crc: UInt32
    }
    private let handle: FileHandle
    private let length: Int
    private(set) var entries: [Entry] = []
    private var closed = false
    init(url: URL) throws {
        try BookLimits.check(url)
        handle = try FileHandle(forReadingFrom: url)
        length = (try url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        do { try index() } catch {
            try? handle.close()
            throw error
        }
    }
    deinit { close() }
    func close() {
        if !closed {
            closed = true
            try? handle.close()
        }
    }
    private func read(_ offset: Int, _ count: Int) throws -> Data {
        guard !closed, offset >= 0, count >= 0, offset <= length, count <= length - offset else {
            throw BookImportError.corrupt
        }
        try handle.seek(toOffset: UInt64(offset))
        guard let data = try handle.read(upToCount: count), data.count == count else {
            throw BookImportError.corrupt
        }
        return data
    }
    private static func u16(_ d: Data, _ i: Int) -> Int { Int(d[i]) | (Int(d[i + 1]) << 8) }
    private static func u32(_ d: Data, _ i: Int) -> Int { u16(d, i) | (u16(d, i + 2) << 16) }
    private func index() throws {
        guard length >= 22 else { throw BookImportError.corrupt }
        let tailStart = max(0, length - 65_557)
        let tail = try read(max(0, length - 65_557), min(length, 65_557))
        guard
            let end = stride(from: tail.count - 22, through: 0, by: -1).first(where: {
                Self.u32(tail, $0) == 0x0605_4b50 && $0 + 22 + Self.u16(tail, $0 + 20) == tail.count
            })
        else { throw BookImportError.corrupt }
        guard Self.u16(tail, end + 4) == 0, Self.u16(tail, end + 6) == 0,
            Self.u16(tail, end + 8) == Self.u16(tail, end + 10)
        else { throw BookImportError.corrupt }
        let count = Self.u16(tail, end + 10)
        let centralSize = Self.u32(tail, end + 12)
        var cursor = Self.u32(tail, end + 16)
        var expanded = 0
        guard count <= BookLimits.count else { throw BookImportError.tooLarge }
        let centralEnd = cursor + centralSize
        guard centralEnd <= tailStart + end else { throw BookImportError.corrupt }
        for _ in 0..<count {
            let h = try read(cursor, 46)
            guard Self.u32(h, 0) == 0x0201_4b50 else { throw BookImportError.corrupt }
            guard Self.u16(h, 8) & 1 == 0 else { throw BookImportError.protected }
            let method = Self.u16(h, 10)
            let size = Self.u32(h, 24)
            let compressed = Self.u32(h, 20)
            guard method == 0 || method == 8 else { throw BookImportError.unsupportedCodec }
            expanded += size
            guard size <= BookLimits.entry, compressed <= BookLimits.entry,
                expanded <= BookLimits.input
            else { throw BookImportError.tooLarge }
            let n = Self.u16(h, 28)
            let extra = Self.u16(h, 30)
            let comment = Self.u16(h, 32)
            guard let name = String(data: try read(cursor + 46, n), encoding: .utf8),
                !name.contains("\0")
            else { throw BookImportError.corrupt }
            entries.append(
                Entry(
                    name: name, offset: Self.u32(h, 42), compressed: compressed, size: size,
                    method: method,
                    crc: UInt32(Self.u32(h, 16))))
            cursor += 46 + n + extra + comment
            guard cursor <= centralEnd else { throw BookImportError.corrupt }
        }
        guard cursor == centralEnd else { throw BookImportError.corrupt }
    }
    func data(_ entry: Entry) throws -> Data {
        let h = try read(entry.offset, 30)
        guard Self.u32(h, 0) == 0x0403_4b50, Self.u16(h, 6) & 1 == 0,
            Self.u16(h, 8) == entry.method
        else { throw BookImportError.corrupt }
        let nameLength = Self.u16(h, 26)
        let localName = try read(entry.offset + 30, nameLength)
        guard String(data: localName, encoding: .utf8) == entry.name else {
            throw BookImportError.corrupt
        }
        let start = entry.offset + 30 + nameLength + Self.u16(h, 28)
        let payload = try read(start, entry.compressed)
        let result: Data
        if entry.method == 0 {
            guard payload.count == entry.size else { throw BookImportError.corrupt }
            result = payload
        } else if entry.size == 0 {
            result = Data()
        } else {
            var decoded = Data(count: entry.size + 1)
            let written = decoded.withUnsafeMutableBytes { dst in
                payload.withUnsafeBytes { src in
                    compression_decode_buffer(
                        dst.bindMemory(to: UInt8.self).baseAddress!, entry.size + 1,
                        src.bindMemory(to: UInt8.self).baseAddress!, payload.count, nil,
                        COMPRESSION_ZLIB)
                }
            }
            guard written == entry.size else { throw BookImportError.corrupt }
            decoded.count = written
            result = decoded
        }
        let checksum = result.withUnsafeBytes { ptr in
            crc32(0, ptr.bindMemory(to: Bytef.self).baseAddress, uInt(result.count))
        }
        guard UInt32(checksum) == entry.crc else { throw BookImportError.corrupt }
        return result
    }
}
