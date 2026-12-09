package com.elearning.openbook.formats

import com.elearning.openbook.epub.EpubArchive
import com.elearning.openbook.model.RawBook
import java.io.File
import java.io.DataInputStream
import java.nio.file.Files
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream

internal object KindleNative {
    init { System.loadLibrary("openbookkindle") }
    external fun decodeNative(source: ByteArray, directory: ByteArray): Int
}

object KindleReader {
    private fun <T> withEpub(file: File, read: (File, BookFormat) -> T): T {
        if (Thread.currentThread().isInterrupted) throw java.io.InterruptedIOException()
        BookLimits.checkFile(file)
        val root = Files.createTempDirectory("openbook-kindle-").toFile()
        try {
            val code = KindleNative.decodeNative(file.absolutePath.toByteArray(Charsets.UTF_8), root.absolutePath.toByteArray(Charsets.UTF_8))
            if (code == 6) throw java.io.InterruptedIOException()
            if (code != 0) throw BookImportException(when (code) {
                1 -> BookImportError.UNSUPPORTED
                3 -> BookImportError.PROTECTED
                4 -> BookImportError.TOO_LARGE
                5 -> BookImportError.UNSUPPORTED_LAYOUT
                else -> BookImportError.CORRUPT
            })
            if (Thread.currentThread().isInterrupted) throw java.io.InterruptedIOException()
            val names = ArrayList<String>()
            val kind = DataInputStream(File(root, "book.obk").inputStream()).use { input ->
                check(input.readInt() == 0x4f424b31)
                val format = if (input.readInt() >= 8) BookFormat.AZW3 else BookFormat.MOBI
                fun text(): String {
                    val size = input.readInt()
                    if (size < 0 || size > BookLimits.ENTRY || size > input.available()) throw BookImportException(BookImportError.CORRUPT)
                    return ByteArray(size).also(input::readFully).toString(Charsets.UTF_8)
                }
                repeat(3) { text() }
                val chapters = input.readInt()
                val resources = input.readInt()
                if (chapters <= 0 || resources < 0 || chapters.toLong() + resources > BookLimits.COUNT) throw BookImportException(BookImportError.TOO_LARGE)
                repeat(chapters + resources) {
                    val name = text()
                    if (name.isEmpty() || name.contains('/') || name.contains('\\') || name == ".." || name in names) throw BookImportException(BookImportError.CORRUPT)
                    names += name
                }
                format
            }
            if ("content.opf" !in names) throw BookImportException(BookImportError.CORRUPT)
            val epub = File(root, "converted.epub")
            ZipOutputStream(epub.outputStream()).use { zip ->
                fun bytes(name: String, data: ByteArray) { zip.putNextEntry(ZipEntry(name)); zip.write(data); zip.closeEntry() }
                bytes("mimetype", "application/epub+zip".toByteArray())
                bytes("META-INF/container.xml", """<?xml version="1.0"?><container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container"><rootfiles><rootfile full-path="content.opf" media-type="application/oebps-package+xml"/></rootfiles></container>""".toByteArray())
                for (name in names) {
                    if (Thread.currentThread().isInterrupted) throw java.io.InterruptedIOException()
                    zip.putNextEntry(ZipEntry(name))
                    File(root, name).inputStream().use { it.copyTo(zip, 32768) }
                    zip.closeEntry()
                }
            }
            return read(epub, kind)
        } finally { root.deleteRecursively() }
    }
    fun read(file: File): RawBook = withEpub(file) { epub, _ ->
        val raw = EpubArchive.read(epub)
        raw.copy(chapters = raw.chapters.map { it.copy(html = BookMarkup.sanitize(it.html, it.images.keys)) })
    }
    fun format(file: File): BookFormat = withEpub(file) { _, format -> format }
    fun metadata(file: File): EpubArchive.Metadata = withEpub(file) { epub, _ -> EpubArchive.readMetadata(epub) }
}
