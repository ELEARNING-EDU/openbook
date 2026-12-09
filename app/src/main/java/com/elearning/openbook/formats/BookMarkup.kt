package com.elearning.openbook.formats

/** Only safe, local markup reaches the platform HTML importer. No CSS/JS/network URLs. */
object BookMarkup {
    private val blocked = setOf("head", "script", "style", "iframe", "object", "svg", "math", "template")
    private val allowed = setOf("div", "p", "h1", "h2", "h3", "h4", "h5", "h6", "span", "b", "strong", "i", "em", "u", "s", "sub", "sup", "ul", "ol", "li", "table", "thead", "tbody", "tr", "td", "th", "blockquote", "br", "hr", "code", "pre", "dl", "dt", "dd", "section", "article", "figure", "figcaption", "ruby", "rt", "rp", "a")
    private val attributes = Regex("""\b(src|id|href)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))""", RegexOption.IGNORE_CASE)
    fun sanitize(html: String, resources: Set<String>): String {
        val output = StringBuilder()
        val stack = ArrayList<String>()
        var cursor = 0
        while (cursor < html.length) {
            val start = html.indexOf('<', cursor)
            if (start < 0) { if (stack.isEmpty()) output.append(html, cursor, html.length); break }
            if (stack.isEmpty()) output.append(html, cursor, start)
            if (html.startsWith("<!--", start)) {
                val end = html.indexOf("-->", start + 4)
                if (end < 0) break
                cursor = end + 3; continue
            }
            var end = start + 1
            var quote: Char? = null
            while (end < html.length) {
                val c = html[end]
                if (quote != null) { if (c == quote) quote = null }
                else if (c == '\'' || c == '"') quote = c
                else if (c == '>') break
                end++
            }
            if (end == html.length) break
            val raw = html.substring(start + 1, end).trim()
            cursor = end + 1
            val closing = raw.startsWith('/')
            val name = raw.removePrefix("/").takeWhile { it.isLetterOrDigit() }.lowercase(java.util.Locale.ROOT)
            if (name in blocked) {
                if (closing) { if (stack.lastOrNull() == name) stack.removeAt(stack.lastIndex) }
                else stack.add(name)
                continue
            }
            if (stack.isNotEmpty()) continue
            val tag = if (name == "body") "div" else name
            if (tag == "img") {
                if (!closing) {
                    val attrs = attributes.findAll(raw).associate { match -> match.groupValues[1].lowercase() to match.groupValues.drop(2).firstOrNull { it.isNotEmpty() }.orEmpty() }
                    val source = attrs["src"]
                    if (source != null && source in resources && source.matches(Regex("[A-Za-z0-9._-]+"))) output.append("<img src=\"").append(source).append("\">")
                }
            } else if (tag in allowed) {
                output.append(if (closing) "</" else "<").append(tag).append('>')
            }
        }
        return output.toString()
    }
}
