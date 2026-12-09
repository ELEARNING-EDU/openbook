import Foundation
import UIKit

enum BookDocuments {
    static func validate(url: URL) throws -> BookFormat {
        let format = try BookProbe.inspect(url: url)
        if format.fixed {
            let doc = try openFixed(url: url, format: format)
            doc.close()
        }
        return format
    }
    static func metadata(url: URL) throws -> EpubArchiveReader.Metadata {
        let format = try BookFormat.of(url) ?? BookProbe.inspect(url: url)
        switch format {
        case .epub: return try EpubArchiveReader.readMetadata(url: url)
        case .mobi, .azw3: return try KindleReader.metadata(url: url)
        case .fb2:
            let raw = try Fb2Reader.read(url: url)
            return EpubArchiveReader.Metadata(title: raw.title, author: raw.author)
        default:
            return EpubArchiveReader.Metadata(
                title: url.deletingPathExtension().lastPathComponent, author: "")
        }
    }
    static func cover(url: URL) throws -> Data? {
        let format = BookFormat.of(url) ?? .epub
        if format == .epub { return try EpubArchiveReader.coverData(url: url) }
        if format == .mobi || format == .azw3 { return try KindleReader.cover(url: url) }
        if format == .fb2 {
            return try Fb2Reader.cover(url: url)
        }
        guard format.fixed else { return nil }
        let doc = try openFixed(url: url, format: format)
        defer { doc.close() }
        return UIImage(cgImage: try doc.render(index: 0, widthPx: 240, heightPx: 360)).pngData()
    }
    static func openFixed(url: URL, format: BookFormat) throws -> FixedPageDocument {
        switch format {
        case .pdf: return try PdfPageDocument(url: url)
        case .cbz: return try CbzPageDocument(url: url)
        default: throw BookImportError.unsupported
        }
    }
    static func copyLimited(from source: URL, to destination: URL) throws {
        try BookLimits.check(source)
        let input = try FileHandle(forReadingFrom: source)
        defer { try? input.close() }
        guard FileManager.default.createFile(atPath: destination.path, contents: nil) else {
            throw BookImportError.corrupt
        }
        let output = try FileHandle(forWritingTo: destination)
        defer { try? output.close() }
        var count = 0
        while let bytes = try input.read(upToCount: 64 * 1024), !bytes.isEmpty {
            try Task.checkCancellation()
            count += bytes.count
            guard count <= BookLimits.input else { throw BookImportError.tooLarge }
            try output.write(contentsOf: bytes)
        }
    }
}
