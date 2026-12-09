import Foundation

enum BookProbe {
    static func inspect(url: URL) throws -> BookFormat {
        try BookLimits.check(url)
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let head = try handle.read(upToCount: 1024) ?? Data()
        if head.starts(with: Data("%PDF-".utf8)) { return .pdf }
        if head.starts(with: [0x50, 0x4b]) {
            let zip = try BoundedZipReader(url: url)
            defer { zip.close() }
            if zip.entries.contains(where: { $0.name.lowercased() == "meta-inf/container.xml" }) {
                try EpubArchiveReader.validate(url: url)
                return .epub
            }
            _ = try ArchivePageIndex.entries(zip.entries.map(\.name))
            return .cbz
        }
        let signature = String(decoding: head, as: UTF8.self).replacingOccurrences(
            of: "\0", with: "")
        if signature.contains("FictionBook") {
            _ = try Fb2Reader.read(url: url)
            return .fb2
        }
        if head.count >= 68,
            ["BOOKMOBI", "TEXtREAd"].contains(String(decoding: head[60..<68], as: UTF8.self))
        {
            return try KindleReader.format(url: url)
        }
        throw BookImportError.unsupported
    }
}
