import Foundation
import zlib

/// A streaming stored-entry ZIP writer for the temporary Kindle-to-EPUB package.
/// Does not keep the book's images or the complete ZIP in memory.
enum StoredZipWriter {
    static func write(_ files: [(String, URL)], to destination: URL) throws {
        guard files.count <= BookLimits.count else { throw BookImportError.tooLarge }
        guard FileManager.default.createFile(atPath: destination.path, contents: nil) else {
            throw BookImportError.corrupt
        }
        let output = try FileHandle(forWritingTo: destination)
        defer { try? output.close() }
        var central = Data()
        var offset: UInt32 = 0
        func u16(_ n: UInt16) -> Data {
            var value = n.littleEndian
            return withUnsafeBytes(of: &value) { Data($0) }
        }
        func u32(_ n: UInt32) -> Data {
            var value = n.littleEndian
            return withUnsafeBytes(of: &value) { Data($0) }
        }
        for (name, url) in files {
            try Task.checkCancellation()
            let bytes = Data(name.utf8)
            guard bytes.count <= 4096, !name.hasPrefix("/"),
                !name.split(separator: "/").contains("..")
            else { throw BookImportError.corrupt }
            let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            guard size >= 0, size <= BookLimits.entry else { throw BookImportError.tooLarge }
            let input = try FileHandle(forReadingFrom: url)
            defer { try? input.close() }
            var checksum: uLong = 0
            var counted = 0
            while let data = try input.read(upToCount: 32768), !data.isEmpty {
                counted += data.count
                guard counted <= BookLimits.entry else { throw BookImportError.tooLarge }
                checksum = data.withUnsafeBytes {
                    crc32(checksum, $0.bindMemory(to: Bytef.self).baseAddress, uInt(data.count))
                }
            }
            guard counted == size else { throw BookImportError.corrupt }
            let crc = UInt32(checksum)
            let length = UInt32(size)
            var header = u32(0x0403_4b50)
            header += u16(20) + u16(0x800) + u16(0) + u16(0) + u16(33)
            header +=
                u32(crc) + u32(length) + u32(length) + u16(UInt16(bytes.count)) + u16(0) + bytes
            try output.write(contentsOf: header)
            try input.seek(toOffset: 0)
            var written = 0
            while let data = try input.read(upToCount: 32768), !data.isEmpty {
                try Task.checkCancellation()
                written += data.count
                guard written <= size else { throw BookImportError.corrupt }
                try output.write(contentsOf: data)
            }
            guard written == size else { throw BookImportError.corrupt }
            var entry = u32(0x0201_4b50)
            entry += u16(20) + u16(20) + u16(0x800) + u16(0) + u16(0) + u16(33)
            entry += u32(crc) + u32(length) + u32(length) + u16(UInt16(bytes.count))
            entry += u16(0) + u16(0) + u16(0) + u16(0) + u32(0) + u32(offset) + bytes
            central += entry
            let next = UInt64(offset) + UInt64(header.count) + UInt64(size)
            guard next <= BookLimits.input else { throw BookImportError.tooLarge }
            offset = UInt32(next)
        }
        try output.write(contentsOf: central)
        let count = UInt16(files.count)
        let end =
            u32(0x0605_4b50) + u16(0) + u16(0) + u16(count) + u16(count)
            + u32(UInt32(central.count))
            + u32(offset) + u16(0)
        try output.write(contentsOf: end)
    }
}
