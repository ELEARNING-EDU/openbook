package com.elearning.openbook.formats

import com.elearning.openbook.model.RawBook
import com.elearning.openbook.model.RawChapter
import com.elearning.openbook.model.TocEntry
import org.w3c.dom.Element
import org.w3c.dom.Node
import java.io.File
import javax.xml.parsers.DocumentBuilderFactory

object Fb2Reader {
    private data class Parsed(val book: RawBook, val cover: ByteArray?)
    fun read(file: File): RawBook = parse(file).book
    fun metadata(file: File): com.elearning.openbook.epub.EpubArchive.Metadata {
        val parsed = parse(file)
        return com.elearning.openbook.epub.EpubArchive.Metadata(parsed.book.title, parsed.book.author,
            parsed.cover, language = parsed.book.language)
    }
    private fun parse(file: File): Parsed {
        BookLimits.checkFile(file)
        if (file.length() > BookLimits.ENTRY) throw BookImportException(BookImportError.TOO_LARGE)
        try {
            preflight(file)
            val factory = DocumentBuilderFactory.newInstance().apply {
                isNamespaceAware = true
                isExpandEntityReferences = false
            }
            val builder = factory.newDocumentBuilder()
            builder.setEntityResolver { _, _ -> throw org.xml.sax.SAXException("external entities forbidden") }
            val document = builder.parse(file)
            val root = document.documentElement
            if (root.localName != "FictionBook" && root.nodeName != "FictionBook") fail()
            val info = root.getElementsByTagNameNS("*", "title-info").item(0) as? Element
            fun field(parent: Element?, name: String): String =
                parent?.getElementsByTagNameNS("*", name)?.item(0)?.textContent?.trim().orEmpty()
            val images = HashMap<String, ByteArray>()
            val binaries = root.getElementsByTagNameNS("*", "binary")
            var total = 0L
            for (i in 0 until binaries.length) {
                val node = binaries.item(i) as Element
                val bytes = java.util.Base64.getMimeDecoder().decode(node.textContent)
                total += bytes.size
                if (total > BookLimits.INPUT || bytes.size > BookLimits.ENTRY) throw BookImportException(BookImportError.TOO_LARGE)
                images[node.getAttribute("id")] = bytes
            }
            val chapters = ArrayList<RawChapter>()
            fun addSection(section: Element) {
                val content = StringBuilder()
                val title = section.children().filterIsInstance<Element>().firstOrNull { it.tag() == "title" }?.textContent?.trim()
                fun flush() {
                    if (content.isNotBlank()) {
                        chapters += RawChapter(title ?: "${chapters.size + 1}", "fb2-${chapters.size}.html", content.toString(), images)
                    }
                    content.clear()
                }
                for (node in section.children()) {
                    if (node is Element && node.tag() == "section") { flush(); addSection(node) }
                    else content.append(html(node))
                }
                flush()
            }
            for (body in root.children().filterIsInstance<Element>().filter { it.tag() == "body" }) addSection(body)
            if (chapters.isEmpty()) fail()
            val coverImage = (info?.getElementsByTagNameNS("*", "coverpage")?.item(0) as? Element)
                ?.getElementsByTagNameNS("*", "image")?.item(0) as? Element
            val coverHref = coverImage?.getAttributeNS("http://www.w3.org/1999/xlink", "href").orEmpty()
            val cover = coverHref.takeIf { it.startsWith("#") }?.drop(1)?.let(images::get)
            return Parsed(RawBook(field(info, "book-title").ifBlank { file.nameWithoutExtension },
                info?.getElementsByTagNameNS("*", "author")?.let { authors ->
                    (0 until authors.length).joinToString(", ") { index ->
                        val author = authors.item(index) as Element
                        listOf("first-name", "middle-name", "last-name").map { field(author, it) }.filter { it.isNotEmpty() }.joinToString(" ")
                    }
                }.orEmpty(), chapters, chapters.mapIndexed { index, c -> TocEntry(c.title, index) }, field(info, "lang")), cover)
        } catch (e: BookImportException) { throw e }
        catch (error: Exception) { throw BookImportException(BookImportError.CORRUPT, error) }
    }
    private fun preflight(file: File) {
        // Android's Harmony parser does not implement Xerces security feature URIs.
        // Reject DTD/entity declarations before either native XML parser sees input,
        // including UTF-16/32 encodings, then bound the tree with a SAX pass.
        file.inputStream().use { input ->
            val buffer = ByteArray(8192)
            var tail = ""
            while (true) {
                val n = input.read(buffer)
                if (n < 0) break
                val text = tail + String(buffer, 0, n, Charsets.ISO_8859_1).replace("\u0000", "").uppercase(java.util.Locale.ROOT)
                if (text.contains("<!DOCTYPE") || text.contains("<!ENTITY")) fail()
                tail = text.takeLast(32)
            }
        }
        val factory = javax.xml.parsers.SAXParserFactory.newInstance().apply { isNamespaceAware = true }
        val reader = factory.newSAXParser().xmlReader
        reader.entityResolver = org.xml.sax.EntityResolver { _, _ -> throw org.xml.sax.SAXException("external entities forbidden") }
        reader.contentHandler = object : org.xml.sax.helpers.DefaultHandler() {
            private var depth = 0
            private var nodes = 0
            override fun startElement(uri: String?, localName: String?, qName: String?, attributes: org.xml.sax.Attributes?) {
                depth++; nodes++
                if (depth > 128 || nodes > 100_000) throw BookImportException(BookImportError.TOO_LARGE)
            }
            override fun endElement(uri: String?, localName: String?, qName: String?) { depth-- }
        }
        file.inputStream().use { reader.parse(org.xml.sax.InputSource(it)) }
    }
    private fun Node.children(): List<Node> = (0 until childNodes.length).map { childNodes.item(it) }
    private fun Element.tag(): String = localName ?: tagName
    private fun escape(s: String): String = s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;")
    private fun html(node: Node): String {
        if (node.nodeType == Node.TEXT_NODE || node.nodeType == Node.CDATA_SECTION_NODE) return escape(node.nodeValue.orEmpty())
        if (node !is Element) return ""
        if (node.tag() == "image") {
            val id = node.getAttributeNS("http://www.w3.org/1999/xlink", "href").removePrefix("#")
            return "<img src=\"${escape(id)}\"/>"
        }
        val tag = when (node.tag()) {
            "title" -> "h2"; "subtitle" -> "h3"; "strong" -> "strong"; "emphasis" -> "em"
            "p", "v" -> "p"; "cite", "epigraph" -> "blockquote"; "empty-line" -> "br"
            else -> "div"
        }
        return "<$tag>" + node.children().joinToString("") { html(it) } + "</$tag>"
    }
    private fun fail(): Nothing = throw BookImportException(BookImportError.CORRUPT)
}
