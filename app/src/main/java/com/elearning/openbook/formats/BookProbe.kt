package com.elearning.openbook.formats

import java.io.File
import java.util.zip.ZipFile
import com.elearning.openbook.epub.EpubArchive

object BookProbe {
    fun inspect(file: File): BookFormat {
        BookLimits.checkFile(file)
        val head = file.inputStream().use { input -> ByteArray(1024).let { it.copyOf(input.read(it).coerceAtLeast(0)) } }
        if (head.take(5).toByteArray().contentEquals("%PDF-".toByteArray())) return BookFormat.PDF
        if (head.size >= 4 && head[0] == 80.toByte() && head[1] == 75.toByte()) {
            try {
                ZipFile(file).use { zip ->
                    val entries = zip.entries().asSequence().toList()
                    if (entries.any { it.name.equals("META-INF/container.xml", true) }) {
                        EpubArchive.readMetadata(file)
                        return BookFormat.EPUB
                    }
                    checkArchiveSizes(entries.map { it.size })
                    ArchivePageIndex.openEntries(entries.map { it.name })
                    return BookFormat.CBZ
                }
            } catch (e: BookImportException) { throw e }
            catch (e: com.elearning.openbook.model.EpubException) { throw e }
            catch (_: Exception) { throw BookImportException(BookImportError.CORRUPT) }
        }
        val signature = head.toString(Charsets.UTF_8).replace("\u0000", "")
        if (signature.contains("FictionBook")) {
            Fb2Reader.read(file)
            return BookFormat.FB2
        }
        if (head.size >= 68 && head.copyOfRange(60, 68).toString(Charsets.US_ASCII) in setOf("BOOKMOBI", "TEXtREAd")) {
            return KindleReader.format(file)
        }
        throw BookImportException(BookImportError.UNSUPPORTED)
    }

    fun checkArchiveSizes(sizes: List<Long>) {
        if (sizes.size > BookLimits.COUNT || sizes.any { it < 0 || it > BookLimits.ENTRY } ||
            sizes.sum() > BookLimits.INPUT) throw BookImportException(BookImportError.TOO_LARGE)
    }
}
