package com.elearning.openbook.formats

import com.elearning.openbook.epub.EpubArchive
import com.elearning.openbook.model.RawBook
import java.io.File

object BookLoader {
    fun loadReflowable(file: File, format: BookFormat): RawBook = when (format) {
        BookFormat.EPUB -> EpubArchive.read(file)
        BookFormat.FB2 -> Fb2Reader.read(file)
        BookFormat.MOBI, BookFormat.AZW3 -> KindleReader.read(file)
        else -> throw BookImportException(BookImportError.UNSUPPORTED)
    }
}

/** Metadata/validation boundary used on the import worker, never in composables. */
object BookDocuments {
    fun metadata(file: File, format: BookFormat): EpubArchive.Metadata {
        if (format == BookFormat.EPUB) return EpubArchive.readMetadata(file)
        if (format == BookFormat.FB2) return Fb2Reader.metadata(file)
        if (format == BookFormat.MOBI || format == BookFormat.AZW3) return KindleReader.metadata(file)
        if (!format.fixed) {
            val raw = BookLoader.loadReflowable(file, format)
            return EpubArchive.Metadata(raw.title, raw.author, language = raw.language)
        }
        val document = openFixed(file, format)
        return document.use {
            val cover = it.render(0, 240, 360)
            val data = java.io.ByteArrayOutputStream()
            try { cover.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, data) }
            finally { cover.recycle() }
            EpubArchive.Metadata(file.nameWithoutExtension, "", data.toByteArray())
        }
    }
    fun openFixed(file: File, format: BookFormat): FixedPageDocument = when (format) {
        BookFormat.PDF -> PdfPageDocument(file)
        BookFormat.CBZ -> CbzPageDocument(file)
        else -> throw BookImportException(BookImportError.UNSUPPORTED)
    }
}
