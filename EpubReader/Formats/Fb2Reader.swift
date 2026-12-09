import Foundation

enum Fb2Reader {
    private final class Node {
        let tag: String
        let attributes: [String: String]
        var parts: [Part] = []
        init(_ tag: String, _ attributes: [String: String]) {
            self.tag = tag
            self.attributes = attributes
        }
        var children: [Node] {
            parts.compactMap {
                if case .node(let n) = $0 { return n }
                return nil
            }
        }
        var text: String {
            parts.map {
                if case .text(let s) = $0 { return s }
                if case .node(let n) = $0 { return n.text }
                return ""
            }.joined()
        }
        func first(_ name: String) -> Node? {
            if tag == name { return self }
            return children.lazy.compactMap { $0.first(name) }.first
        }
    }
    private enum Part {
        case text(String)
        case node(Node)
    }
    private final class Parser: NSObject, XMLParserDelegate {
        var root: Node?
        var stack: [Node] = []
        var invalid = false
        var count = 0
        func parser(
            _ parser: XMLParser, didStartElement name: String, namespaceURI: String?,
            qualifiedName: String?, attributes: [String: String]
        ) {
            count += 1
            guard count <= 100_000, stack.count < 128 else {
                invalid = true
                parser.abortParsing()
                return
            }
            let node = Node(name.components(separatedBy: ":").last ?? name, attributes)
            if let parent = stack.last { parent.parts.append(.node(node)) } else { root = node }
            stack.append(node)
        }
        func parser(_ parser: XMLParser, foundCharacters string: String) {
            stack.last?.parts.append(.text(string))
        }
        func parser(_ parser: XMLParser, foundCDATA block: Data) {
            stack.last?.parts.append(.text(String(decoding: block, as: UTF8.self)))
        }
        func parser(
            _ parser: XMLParser, didEndElement: String, namespaceURI: String?,
            qualifiedName: String?
        ) { if !stack.isEmpty { stack.removeLast() } }
        func parser(_ parser: XMLParser, resolveExternalEntityName name: String, systemID: String?)
            -> Data?
        {
            invalid = true
            parser.abortParsing()
            return nil
        }
    }
    static func read(url: URL) throws -> RawBook { try parse(url: url).book }
    static func cover(url: URL) throws -> Data? { try parse(url: url).cover }
    private static func parse(url: URL) throws -> (book: RawBook, cover: Data?) {
        try BookLimits.check(url)
        let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        guard size <= BookLimits.entry else { throw BookImportError.tooLarge }
        let data = try Data(contentsOf: url)
        let scan = String(decoding: data, as: UTF8.self).replacingOccurrences(of: "\0", with: "")
            .uppercased()
        guard !scan.contains("<!DOCTYPE"), !scan.contains("<!ENTITY") else {
            throw BookImportError.corrupt
        }
        let handler = Parser()
        let parser = XMLParser(data: data)
        parser.shouldResolveExternalEntities = false
        parser.delegate = handler
        guard parser.parse(), !handler.invalid, let root = handler.root, root.tag == "FictionBook"
        else { throw BookImportError.corrupt }
        let info = root.first("title-info")
        func field(_ n: Node?, _ tag: String) -> String {
            n?.first(tag)?.text.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        }
        var images: [String: Data] = [:]
        var total = 0
        for binary in root.children where binary.tag == "binary" {
            guard let bytes = Data(base64Encoded: binary.text, options: .ignoreUnknownCharacters),
                let id = binary.attributes["id"]
            else { throw BookImportError.corrupt }
            total += bytes.count
            guard bytes.count <= BookLimits.entry, total <= BookLimits.input else {
                throw BookImportError.tooLarge
            }
            images[id] = bytes
        }
        var chapters: [RawChapter] = []
        func append(_ section: Node) {
            var markup = ""
            let title = section.children.first(where: { $0.tag == "title" })?.text
                .trimmingCharacters(
                    in: .whitespacesAndNewlines)
            func flush() {
                if !markup.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    chapters.append(
                        RawChapter(
                            title: title ?? "\(chapters.count + 1)",
                            href: "fb2-\(chapters.count).html",
                            html: Data(markup.utf8), images: images))
                }
                markup = ""
            }
            for part in section.parts {
                if case .node(let child) = part, child.tag == "section" {
                    flush()
                    append(child)
                } else {
                    markup += html(part)
                }
            }
            flush()
        }
        root.children.filter { $0.tag == "body" }.forEach(append)
        guard !chapters.isEmpty else { throw BookImportError.corrupt }
        let title = field(info, "book-title")
        let author =
            info?.children.filter { $0.tag == "author" }.map { n in
                ["first-name", "middle-name", "last-name"].map { field(n, $0) }.filter {
                    !$0.isEmpty
                }
                .joined(separator: " ")
            }.joined(separator: ", ") ?? ""
        let coverImage = info?.first("coverpage")?.first("image")
        let reference =
            coverImage?.attributes["l:href"] ?? coverImage?.attributes["xlink:href"]
            ?? coverImage?.attributes["href"] ?? ""
        let cover = reference.hasPrefix("#") ? images[String(reference.dropFirst())] : nil
        return (
            RawBook(
                title: title.isEmpty ? url.deletingPathExtension().lastPathComponent : title,
                author: author,
                language: field(info, "lang"), chapters: chapters), cover
        )
    }
    private static func escape(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;").replacingOccurrences(
                of: "\"", with: "&quot;")
    }
    private static func html(_ part: Part) -> String {
        if case .text(let s) = part { return escape(s) }
        guard case .node(let n) = part else { return "" }
        if n.tag == "image" {
            let href =
                (n.attributes["l:href"] ?? n.attributes["xlink:href"] ?? n.attributes["href"] ?? "")
                .drop(
                    while: { $0 == "#" })
            return "<img src=\"\(escape(String(href)))\"/>"
        }
        let tag: String
        switch n.tag {
        case "title": tag = "h2"
        case "subtitle": tag = "h3"
        case "p", "v": tag = "p"
        case "emphasis": tag = "em"
        case "strong": tag = "strong"
        case "cite", "epigraph": tag = "blockquote"
        case "empty-line": tag = "br"
        default: tag = "div"
        }
        return "<\(tag)>" + n.parts.map(html).joined() + "</\(tag)>"
    }
}
