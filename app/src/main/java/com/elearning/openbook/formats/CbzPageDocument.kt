package com.elearning.openbook.formats

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import java.io.ByteArrayInputStream
import java.io.IOException
import com.elearning.openbook.epub.ZipExtract
import java.io.File
import java.util.zip.ZipFile
import java.util.zip.CRC32

class CbzPageDocument(file: File) : FixedPageDocument {
    private val zip: ZipFile
    private val pages: List<String>
    private val sizes: List<PageSize>
    private val orientations = ArrayList<Int>()
    private var closed = false
    override val pageCount: Int get() = pages.size
    init {
        BookLimits.checkFile(file)
        zip = ZipFile(file)
        try {
            val entries = zip.entries().asSequence().toList()
            BookProbe.checkArchiveSizes(entries.map { it.size })
            pages = ArchivePageIndex.openEntries(entries.map { it.name })
            sizes = pages.map { name ->
                val bytes = data(name)
                val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
                if (bounds.outWidth <= 0 || bounds.outHeight <= 0) throw BookImportException(BookImportError.UNSUPPORTED_CODEC)
                if (bounds.outWidth.toLong() * bounds.outHeight > 100_000_000) throw BookImportException(BookImportError.TOO_LARGE)
                val orientation = if (bounds.outMimeType == "image/jpeg") {
                    try {
                        ExifInterface(ByteArrayInputStream(bytes)).getAttributeInt(ExifInterface.TAG_ORIENTATION,
                            ExifInterface.ORIENTATION_NORMAL).takeIf { it in 1..8 } ?: ExifInterface.ORIENTATION_NORMAL
                    } catch (_: IOException) { ExifInterface.ORIENTATION_NORMAL }
                } else ExifInterface.ORIENTATION_NORMAL
                orientations += orientation
                if (orientation in 5..8) PageSize(bounds.outHeight, bounds.outWidth)
                else PageSize(bounds.outWidth, bounds.outHeight)
            }
        } catch (e: Exception) { zip.close(); throw e }
    }
    private fun data(name: String): ByteArray {
        if (closed) throw BookImportException(BookImportError.CORRUPT)
        val entry = zip.getEntry(name) ?: throw BookImportException(BookImportError.CORRUPT)
        val bytes = zip.getInputStream(entry).use { ZipExtract.readLimited(it, BookLimits.ENTRY, name) }
        if (bytes.size.toLong() != entry.size || CRC32().apply { update(bytes) }.value != entry.crc) throw BookImportException(BookImportError.CORRUPT)
        return bytes
    }
    override fun pageSize(index: Int): PageSize {
        if (closed || index !in sizes.indices) throw BookImportException(BookImportError.CORRUPT)
        return sizes[index]
    }
    override fun render(index: Int, widthPx: Int, heightPx: Int): Bitmap {
        val size = pageSize(index)
        val target = PageRenderSize.fit(size, widthPx, heightPx)
        var sample = 1
        while (size.width / sample > target.width * 2 || size.height / sample > target.height * 2) sample *= 2
        // Decode under the render pixel cap, even for extreme aspect ratios.
        while ((size.width / sample).toLong() * (size.height / sample) > 8_000_000 ||
            maxOf(size.width / sample, size.height / sample) > 4096) sample *= 2
        val bytes = data(pages[index])
        val decoded = BitmapFactory.decodeByteArray(bytes, 0, bytes.size, BitmapFactory.Options().apply {
            inSampleSize = sample; inPreferredConfig = Bitmap.Config.ARGB_8888
        }) ?: throw BookImportException(BookImportError.CORRUPT)
        val matrix = Matrix()
        when (orientations[index]) {
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> matrix.setScale(-1f, 1f)
            ExifInterface.ORIENTATION_ROTATE_180 -> matrix.setRotate(180f)
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> matrix.setScale(1f, -1f)
            ExifInterface.ORIENTATION_TRANSPOSE -> { matrix.setRotate(90f); matrix.postScale(-1f, 1f) }
            ExifInterface.ORIENTATION_ROTATE_90 -> matrix.setRotate(90f)
            ExifInterface.ORIENTATION_TRANSVERSE -> { matrix.setRotate(-90f); matrix.postScale(-1f, 1f) }
            ExifInterface.ORIENTATION_ROTATE_270 -> matrix.setRotate(-90f)
            else -> return decoded
        }
        // Decode was already bounded; EXIF swaps/mirrors dimensions without increasing pixels.
        try {
            val oriented = Bitmap.createBitmap(decoded, 0, 0, decoded.width, decoded.height, matrix, true)
            if (oriented !== decoded) decoded.recycle()
            return oriented
        } catch (error: Throwable) { decoded.recycle(); throw error }
    }
    override fun close() { if (!closed) { closed = true; zip.close() } }
}
