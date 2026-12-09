import Foundation

/// Safe local markup only. In particular, NSAttributedString must never fetch an external stylesheet.
enum BookMarkup {
    private static let blocked: Set<String> = [
        "head", "script", "style", "iframe", "object", "svg", "math", "template",
    ]
    private static let allowed: Set<String> = [
        "div", "p", "h1", "h2", "h3", "h4", "h5", "h6", "span", "b", "strong", "i", "em", "u", "s",
        "sub", "sup", "ul", "ol", "li", "table", "thead", "tbody", "tr", "td", "th", "blockquote",
        "br",
        "hr", "code", "pre", "dl", "dt", "dd", "section", "article", "figure", "figcaption", "ruby",
        "rt", "rp", "a",
    ]
    private static let attributes = try! NSRegularExpression(
        pattern: #"\b(src|id|href)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))"#,
        options: .caseInsensitive)
    static func sanitize(_ html: String, resources: Set<String>) -> String {
        let bytes = Array(html.utf8)
        var cursor = 0
        var output = ""
        var stack: [String] = []
        while cursor < bytes.count {
            guard let start = bytes[cursor...].firstIndex(of: 60) else {
                if stack.isEmpty { output += String(decoding: bytes[cursor...], as: UTF8.self) }
                break
            }
            if stack.isEmpty { output += String(decoding: bytes[cursor..<start], as: UTF8.self) }
            if start + 4 <= bytes.count && bytes[start] == 60 && bytes[start + 1] == 33
                && bytes[start + 2] == 45 && bytes[start + 3] == 45
            {
                var end = start + 4
                while end + 3 <= bytes.count
                    && !(bytes[end] == 45 && bytes[end + 1] == 45 && bytes[end + 2] == 62)
                { end += 1 }
                if end + 3 > bytes.count { break }
                cursor = end + 3
                continue
            }
            var end = start + 1
            var quote: UInt8?
            while end < bytes.count {
                let c = bytes[end]
                if let q = quote {
                    if q == c { quote = nil }
                } else if c == 39 || c == 34 {
                    quote = c
                } else if c == 62 {
                    break
                }
                end += 1
            }
            if end == bytes.count { break }
            let raw = String(decoding: bytes[start + 1..<end], as: UTF8.self).trimmingCharacters(
                in: .whitespacesAndNewlines)
            cursor = end + 1
            let closing = raw.hasPrefix("/")
            let clean = closing ? String(raw.dropFirst()) : raw
            let name = String(clean.prefix { $0.isASCII && ($0.isLetter || $0.isNumber) })
                .lowercased()
            if blocked.contains(name) {
                if closing {
                    if stack.last == name { stack.removeLast() }
                } else {
                    stack.append(name)
                }
                continue
            }
            if !stack.isEmpty { continue }
            let tag = name == "body" ? "div" : name
            if tag == "img" && !closing {
                let text = raw as NSString
                var source: String?
                for match in attributes.matches(
                    in: raw, range: NSRange(location: 0, length: text.length))
                {
                    if text.substring(with: match.range(at: 1)).lowercased() == "src" {
                        for i in 2...4 where match.range(at: i).location != NSNotFound {
                            source = text.substring(with: match.range(at: i))
                        }
                    }
                }
                if let source, resources.contains(source), !source.isEmpty,
                    source.utf8.allSatisfy({
                        (65...90).contains($0) || (97...122).contains($0) || (48...57).contains($0)
                            || [46, 95, 45].contains($0)
                    })
                {
                    output += "<img src=\"\(source)\">"
                }
            } else if allowed.contains(tag) {
                output += closing ? "</\(tag)>" : "<\(tag)>"
            }
        }
        return output
    }
}
