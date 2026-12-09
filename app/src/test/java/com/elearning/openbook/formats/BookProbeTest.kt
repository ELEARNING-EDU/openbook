package com.elearning.openbook.formats

import org.junit.Assert.*
import org.junit.Test
import java.io.File

class BookProbeTest {
    private val fixtures = File("src/test/resources/book-formats")

    @Test fun identifiesContentRatherThanExtension() {
        val renamed = File.createTempFile("openbook", ".epub")
        try {
            renamed.writeBytes(File(fixtures, "sample.pdf").readBytes())
            assertEquals(BookFormat.PDF, BookProbe.inspect(renamed))
        } finally { renamed.delete() }
        assertEquals(BookFormat.FB2, BookProbe.inspect(File(fixtures, "sample.fb2")))
        assertEquals(BookFormat.CBZ, BookProbe.inspect(File(fixtures, "sample.cbz")))
        assertEquals(BookFormat.EPUB, BookProbe.inspect(File("src/main/assets/sample.epub")))
    }

    @Test fun nestedSectionPreservesTrailingTextOrder() {
        val file = File.createTempFile("order", ".fb2")
        try {
            file.writeText("<FictionBook><body><section><p>BEFORE</p><section><p>CHILD</p></section><p>AFTER</p></section></body></FictionBook>")
            val chapters = Fb2Reader.read(file).chapters
            assertEquals(3, chapters.size)
            assertTrue(chapters[0].html.contains("BEFORE"))
            assertTrue(chapters[1].html.contains("CHILD"))
            assertTrue(chapters[2].html.contains("AFTER"))
        } finally { file.delete() }
    }

    @Test fun rejectsUnknownContent() {
        val source = File.createTempFile("openbook", ".fb2")
        try {
            source.writeText("not a book")
            assertThrows(BookImportException::class.java) { BookProbe.inspect(source) }
        } finally { source.delete() }
    }

    @Test fun naturalOrderAndUnsafeNames() {
        assertEquals(listOf("01.png", "2.png", "10.png"),
            listOf("10.png", "2.png", "01.png").sortedWith(NaturalPageOrder))
        assertThrows(BookImportException::class.java) { ArchivePageIndex.openEntries(listOf("../1.png")) }
        assertThrows(BookImportException::class.java) { ArchivePageIndex.openEntries(listOf("a/1.png", "a/1.png")) }
    }

    @Test fun fb2PreservesTextAndFlattensNestedSectionsOnce() {
        val raw = Fb2Reader.read(File(fixtures, "sample.fb2"))
        assertEquals("Sách thử nghiệm", raw.title)
        assertEquals("Minh An", raw.author)
        assertEquals("vi", raw.language)
        assertEquals(3, raw.chapters.size)
        assertTrue(raw.chapters[0].html.contains("Tiếng Việt 😀 é."))
        assertFalse(raw.chapters[0].html.contains("Trang tiếp theo"))
        assertTrue(raw.chapters[1].html.contains("Trang tiếp theo"))
        assertThrows(BookImportException::class.java) { Fb2Reader.read(File(fixtures, "xxe.fb2")) }
    }
    @Test fun fb2CoverUsesDeclaredReferenceInsteadOfFirstBinary() {
        val f = java.io.File.createTempFile("fb2-cover", ".fb2")
        try {
            f.writeText("""<FictionBook xmlns="http://www.gribuser.ru/xml/fictionbook/2.0" xmlns:l="http://www.w3.org/1999/xlink"><description><title-info><book-title>Cover QA</book-title><coverpage><image l:href="#cover"/></coverpage></title-info></description><body><section><p>Text</p></section></body><binary id="illustration">AQI=</binary><binary id="cover">AwQ=</binary></FictionBook>""")
            assertArrayEquals(byteArrayOf(3, 4), BookDocuments.metadata(f, BookFormat.FB2).cover)
            f.writeText(f.readText().replace("""<coverpage><image l:href="#cover"/></coverpage>""", ""))
            assertNull(BookDocuments.metadata(f, BookFormat.FB2).cover)
        } finally { f.delete() }
    }
}
