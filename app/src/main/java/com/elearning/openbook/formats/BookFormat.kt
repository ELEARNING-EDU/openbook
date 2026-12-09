package com.elearning.openbook.formats

import java.io.File

enum class BookFormat(val extension: String, val fixed: Boolean) {
    EPUB("epub", false), PDF("pdf", true), MOBI("mobi", false), AZW3("azw3", false),
    CBZ("cbz", true), FB2("fb2", false);
    companion object {
        fun of(file: File): BookFormat? = entries.firstOrNull { it.extension == file.extension.lowercase() }
    }
}

enum class BookImportError { UNSUPPORTED, CORRUPT, PROTECTED, TOO_LARGE, UNSUPPORTED_LAYOUT, UNSUPPORTED_CODEC }
class BookImportException(val reason: BookImportError, cause: Throwable? = null) : Exception(reason.name, cause)

object BookLimits {
    const val INPUT = 256L * 1024 * 1024
    const val ENTRY = 64L * 1024 * 1024
    const val COUNT = 10_000
    fun checkFile(file: File) {
        if (!file.isFile || file.length() == 0L) throw BookImportException(BookImportError.CORRUPT)
        if (file.length() > INPUT) throw BookImportException(BookImportError.TOO_LARGE)
    }
}
