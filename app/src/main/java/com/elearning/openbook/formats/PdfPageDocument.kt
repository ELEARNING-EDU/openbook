package com.elearning.openbook.formats

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import java.io.File

class PdfPageDocument(file: File) : FixedPageDocument {
    private var renderer: PdfRenderer? = null
    override val pageCount: Int
    init {
        BookLimits.checkFile(file)
        val descriptor = ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
        try {
            val pdf = PdfRenderer(descriptor)
            renderer = pdf
            pageCount = pdf.pageCount
            if (pageCount == 0) throw BookImportException(BookImportError.CORRUPT)
            if (pageCount > BookLimits.COUNT) throw BookImportException(BookImportError.TOO_LARGE)
        } catch (e: Exception) {
            renderer?.close() ?: descriptor.close()
            renderer = null
            if (e is SecurityException) throw BookImportException(BookImportError.PROTECTED)
            if (e is BookImportException) throw e
            throw BookImportException(BookImportError.CORRUPT)
        }
    }
    private fun pdf(): PdfRenderer = renderer ?: throw BookImportException(BookImportError.CORRUPT)
    override fun pageSize(index: Int): PageSize = pdf().openPage(index).use { PageSize(it.width, it.height) }
    override fun render(index: Int, widthPx: Int, heightPx: Int): Bitmap {
        val size = PageRenderSize.fit(pageSize(index), widthPx, heightPx)
        val bitmap = Bitmap.createBitmap(size.width, size.height, Bitmap.Config.ARGB_8888)
        try {
            bitmap.eraseColor(Color.WHITE)
            pdf().openPage(index).use { it.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY) }
            return bitmap
        } catch (e: Exception) { bitmap.recycle(); throw e }
    }
    override fun close() { renderer?.close(); renderer = null }
}
