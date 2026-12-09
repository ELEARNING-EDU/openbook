import Foundation

enum KindleReader {
    private static func withEpub<T>(url: URL, _ read: (URL, BookFormat) throws -> T) throws -> T {
        try Task.checkCancellation()
        try BookLimits.check(url)
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(
            "openbook-kindle-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let code = url.withUnsafeFileSystemRepresentation { source in
            root.withUnsafeFileSystemRepresentation { destination in
                ob_kindle_decode_controlled(
                    source, destination, { _ in Task.isCancelled ? 1 : 0 }, nil)
            }
        }
        switch code {
        case 0: break
        case 1: throw BookImportError.unsupported
        case 3: throw BookImportError.protected
        case 4: throw BookImportError.tooLarge
        case 5: throw BookImportError.unsupportedLayout
        case 6: throw CancellationError()
        default: throw BookImportError.corrupt
        }
        try Task.checkCancellation()
        let manifest = try Data(contentsOf: root.appendingPathComponent("book.obk"))
        var cursor = 0
        func number() throws -> Int {
            guard cursor + 4 <= manifest.count else { throw BookImportError.corrupt }
            let n = manifest[cursor..<cursor + 4].reduce(0) { ($0 << 8) | Int($1) }
            cursor += 4
            return n
        }
        func text() throws -> String {
            let size = try number()
            guard size <= BookLimits.entry, size <= manifest.count - cursor,
                let value = String(data: manifest[cursor..<cursor + size], encoding: .utf8)
            else { throw BookImportError.corrupt }
            cursor += size
            return value
        }
        guard manifest.prefix(4) == Data("OBK1".utf8) else { throw BookImportError.corrupt }
        cursor = 4
        let kind: BookFormat = try number() >= 8 ? .azw3 : .mobi
        for _ in 0..<3 { _ = try text() }
        let chapters = try number()
        let resources = try number()
        guard chapters > 0, chapters + resources <= BookLimits.count else {
            throw BookImportError.tooLarge
        }
        var files: [(String, URL)] = []
        var seen = Set<String>()
        for _ in 0..<(chapters + resources) {
            let name = try text()
            guard !name.isEmpty, !name.contains("/"), !name.contains("\\"), name != "..",
                seen.insert(name).inserted
            else { throw BookImportError.corrupt }
            files.append((name, root.appendingPathComponent(name)))
        }
        guard seen.contains("content.opf") else { throw BookImportError.corrupt }
        let mimetype = root.appendingPathComponent("mimetype")
        let container = root.appendingPathComponent("container.xml")
        try Data("application/epub+zip".utf8).write(to: mimetype)
        try Data(
            "<?xml version=\"1.0\"?><container version=\"1.0\" xmlns=\"urn:oasis:names:tc:opendocument:xmlns:container\"><rootfiles><rootfile full-path=\"content.opf\" media-type=\"application/oebps-package+xml\"/></rootfiles></container>"
                .utf8
        ).write(to: container)
        let epub = root.appendingPathComponent("converted.epub")
        try StoredZipWriter.write(
            [("mimetype", mimetype), ("META-INF/container.xml", container)] + files, to: epub)
        return try read(epub, kind)
    }
    static func read(url: URL) throws -> RawBook {
        try withEpub(url: url) { epub, _ in
            let raw = try EpubArchiveReader.read(url: epub)
            let chapters = raw.chapters.enumerated().map { index, chapter in
                RawChapter(
                    title: chapter.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? (raw.chapters.count == 1 ? raw.title : "\(index + 1)") : chapter.title,
                    href: chapter.href,
                    html: Data(
                        BookMarkup.sanitize(
                            String(decoding: chapter.html, as: UTF8.self),
                            resources: Set(chapter.images.keys)
                        ).utf8), images: chapter.images)
            }
            return RawBook(
                title: raw.title, author: raw.author, language: raw.language, chapters: chapters)
        }
    }
    static func format(url: URL) throws -> BookFormat {
        try withEpub(url: url) { _, format in format }
    }
    static func metadata(url: URL) throws -> EpubArchiveReader.Metadata {
        try withEpub(url: url) { epub, _ in try EpubArchiveReader.readMetadata(url: epub) }
    }
    static func cover(url: URL) throws -> Data? {
        try withEpub(url: url) { epub, _ in try EpubArchiveReader.coverData(url: epub) }
    }
}
