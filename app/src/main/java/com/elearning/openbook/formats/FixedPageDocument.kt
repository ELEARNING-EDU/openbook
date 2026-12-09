package com.elearning.openbook.formats

import android.graphics.Bitmap
import java.io.Closeable
import kotlin.math.floor
import kotlin.math.sqrt

data class PageSize(val width: Int, val height: Int)
interface FixedPageDocument : Closeable {
    val pageCount: Int
    fun pageSize(index: Int): PageSize
    fun render(index: Int, widthPx: Int, heightPx: Int): Bitmap
}
object PageRenderSize {
    fun fit(size: PageSize, width: Int, height: Int): PageSize {
        if (size.width <= 0 || size.height <= 0 || width <= 0 || height <= 0) throw BookImportException(BookImportError.CORRUPT)
        val scale = minOf(width.toDouble() / size.width, height.toDouble() / size.height,
            4096.0 / maxOf(size.width, size.height), sqrt(8_000_000.0 / size.width / size.height))
        return PageSize(maxOf(1, floor(size.width * scale).toInt()), maxOf(1, floor(size.height * scale).toInt()))
    }
}
