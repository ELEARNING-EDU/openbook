package com.elearning.openbook.formats

import android.app.Instrumentation
import android.os.Bundle
import java.io.File

/** Native SDK/NDK checks without introducing an AndroidX test dependency. */
class FormatInstrumentation : Instrumentation() {
    override fun onCreate(arguments: Bundle?) { super.onCreate(arguments); start() }
    override fun onStart() {
        val result = Bundle()
        var status = -1
        val root = File(targetContext.cacheDir, "format-qa-${java.util.UUID.randomUUID()}")
        val imported = ArrayList<String>()
        val library = com.elearning.openbook.library.LibraryStore(targetContext)
        try {
            check(root.mkdirs())
            for (name in context.assets.list("book-formats").orEmpty()) {
                context.assets.open("book-formats/$name").use { input -> File(root, name).outputStream().use { input.copyTo(it) } }
            }
            val fb2 = Fb2Reader.read(File(root, "sample.fb2"))
            check(fb2.title == "Sách thử nghiệm") { "FB2 title mismatch: ${fb2.title}" }
            check(fb2.chapters.size == 3) { "FB2 chapter mismatch" }
            check(runCatching { Fb2Reader.read(File(root, "xxe.fb2")) }.exceptionOrNull() is BookImportException)
            PdfPageDocument(File(root, "sample.pdf")).use { doc ->
                check(doc.pageCount == 2)
                val image = doc.render(0, 200, 300)
                try { check(image.getPixel(10, 10) == android.graphics.Color.RED) { "PDF page pixels mismatch" } }
                finally { image.recycle() }
            }
            CbzPageDocument(File(root, "sample.cbz")).use { doc ->
                check(doc.pageCount == 3)
                val image = doc.render(0, 200, 300)
                try { check(image.getPixel(5, 5) == android.graphics.Color.RED) { "CBZ first page not natural-order red" } }
                finally { image.recycle() }
            }
            for (name in listOf("sample.mobi", "palmdoc.mobi", "sample.azw3")) {
                val raw = KindleReader.read(File(root, name))
                check(raw.title == "OpenBook sample") { "Kindle title mismatch" }
                check(raw.chapters.size == 1 && raw.chapters[0].html.contains("OpenBook mobile format fixture."))
                check(raw.chapters.all { it.title.isNotBlank() } && raw.toc.isNotEmpty()) { "Kindle TOC has missing titles" }
            }
            check(BookProbe.inspect(File(root, "sample.azw3")) == BookFormat.AZW3)
            val huff = KindleReader.read(File(root, "huff-hybrid.mobi"))
            check(huff.title == "Libmobi" && huff.chapters.size == 2 && huff.chapters.any { it.images.isNotEmpty() })
            check(BookProbe.inspect(File(root, "huff-hybrid.mobi")) == BookFormat.AZW3)
            val protected = runCatching { KindleReader.read(File(root, "protected.mobi")) }.exceptionOrNull()
            check(protected is BookImportException && protected.reason == BookImportError.PROTECTED)
            val fixed = runCatching { KindleReader.read(File(root, "fixed.azw3")) }.exceptionOrNull()
            check(fixed is BookImportException && fixed.reason == BookImportError.UNSUPPORTED_LAYOUT)
            val cancelledOutput = File(root, "cancelled").also { check(it.mkdir()) }
            Thread.currentThread().interrupt()
            try {
                val code = KindleNative.decodeNative(File(root, "sample.mobi").absolutePath.toByteArray(), cancelledOutput.absolutePath.toByteArray())
                check(code == 6 && cancelledOutput.list().orEmpty().isEmpty()) { "JNI cancellation did not refuse decode" }
            } finally { Thread.interrupted() }
            for (name in listOf("sample.pdf", "sample.cbz", "sample.fb2", "sample.mobi", "sample.azw3")) {
                val item = library.import(android.net.Uri.fromFile(File(root, name))).book
                imported += item.id
                check(item.format.extension == name.substringAfterLast('.')) { "Import classified $name as ${item.format}" }
                check(library.books().any { it.id == item.id })
            }
            checkFixedPageBackground()
            checkFixedPinch()
            checkCbzExifOrientation(root)
            result.putLong("max_retained_bitmap_bytes", checkFixedSessionStress(root))
            result.putString("openbook_formats", "PASS: PDF/CBZ/FB2/MOBI/AZW3 native SDK+JNI, DRM, XXE, cancellation, import")

        } catch (failure: Throwable) {
            result.putString("openbook_formats", "FAIL: ${failure.javaClass.simpleName}: ${failure.message}")
            result.putString("stack", failure.stackTraceToString())
            status = 0
        } finally {
            if (imported.isNotEmpty()) library.delete(imported)
            root.deleteRecursively()
        }
        finish(status, result)
    }
    private fun checkCbzExifOrientation(root: File) {
        val jpeg = File(root, "orientation6.jpg")
        val source = android.graphics.Bitmap.createBitmap(100, 200, android.graphics.Bitmap.Config.ARGB_8888)
        try {
            val canvas = android.graphics.Canvas(source)
            canvas.drawColor(android.graphics.Color.RED)
            canvas.drawRect(50f, 0f, 100f, 200f, android.graphics.Paint().apply { color = android.graphics.Color.BLUE })
            jpeg.outputStream().use { check(source.compress(android.graphics.Bitmap.CompressFormat.JPEG, 95, it)) }
        } finally { source.recycle() }
        val exif = android.media.ExifInterface(jpeg.absolutePath)
        exif.setAttribute(android.media.ExifInterface.TAG_ORIENTATION, android.media.ExifInterface.ORIENTATION_ROTATE_90.toString())
        exif.saveAttributes()
        val archive = File(root, "orientation6.cbz")
        java.util.zip.ZipOutputStream(archive.outputStream()).use { zip ->
            zip.putNextEntry(java.util.zip.ZipEntry("01.jpg"))
            jpeg.inputStream().use { it.copyTo(zip) }
            zip.closeEntry()
        }
        CbzPageDocument(archive).use { document ->
            check(document.pageSize(0) == PageSize(200, 100)) { "CBZ ignored JPEG EXIF6 geometry: ${document.pageSize(0)}" }
            val image = document.render(0, 200, 100)
            try {
                check(image.width == 200 && image.height == 100)
                val top = image.getPixel(100, 20)
                val bottom = image.getPixel(100, 80)
                check(android.graphics.Color.red(top) > android.graphics.Color.blue(top) + 100 &&
                    android.graphics.Color.blue(bottom) > android.graphics.Color.red(bottom) + 100) { "CBZ EXIF6 pixels not rotated clockwise" }
            } finally { image.recycle() }
        }
    }
    private fun checkFixedPageBackground() {
        runOnMainSync {
            val image = android.graphics.Bitmap.createBitmap(200, 300, android.graphics.Bitmap.Config.ARGB_8888)
            val output = android.graphics.Bitmap.createBitmap(300, 600, android.graphics.Bitmap.Config.ARGB_8888)
            try {
                image.eraseColor(android.graphics.Color.RED)
                val view = com.elearning.openbook.reader.FixedPageView(targetContext)
                view.image = image
                view.layout(0, 0, 300, 600)
                for (scale in listOf(1f, 1.25f)) {
                    view.scale = scale
                    view.draw(android.graphics.Canvas(output))
                    check(output.getPixel(150, 0) == android.graphics.Color.WHITE) { "Top letterbox must match white page paper" }
                    check(output.getPixel(150, 599) == android.graphics.Color.WHITE) { "Bottom letterbox must match white page paper" }
                    check(output.getPixel(150, 300) == android.graphics.Color.RED) { "Page image must remain visible" }
                }
            } finally { image.recycle(); output.recycle() }
        }
    }

    /** A first two-finger gesture must emit scale before a second touch sequence. */
    private fun checkFixedPinch() {
        runOnMainSync {
            val view = com.elearning.openbook.reader.CurlView(targetContext)
            view.layout(0, 0, 1000, 1000)
            val scales = ArrayList<Float>()
            var turns = 0
            view.onZoomRequested = {}
            view.onFixedScaleChanged = { scales += it }
            view.onPageChanged = { turns++ }
            val down = android.os.SystemClock.uptimeMillis()
            fun event(action: Int, span: Float, count: Int = 2, time: Long) {
                val properties = Array(count) { index -> android.view.MotionEvent.PointerProperties().apply {
                    id = index; toolType = android.view.MotionEvent.TOOL_TYPE_FINGER
                } }
                val coordinates = Array(count) { index -> android.view.MotionEvent.PointerCoords().apply {
                    x = 500f + (if (index == 0) -span / 2 else span / 2)
                    y = 500f; pressure = 1f; size = 1f
                } }
                val e = android.view.MotionEvent.obtain(down, down + time, action, count, properties,
                    coordinates, 0, 0, 1f, 1f, 0, 0, android.view.InputDevice.SOURCE_TOUCHSCREEN, 0)
                try { view.onTouchEvent(e) } finally { e.recycle() }
            }
            event(android.view.MotionEvent.ACTION_DOWN, 400f, 1, 0)
            event(android.view.MotionEvent.ACTION_POINTER_DOWN or (1 shl android.view.MotionEvent.ACTION_POINTER_INDEX_SHIFT), 400f, time = 20)
            event(android.view.MotionEvent.ACTION_MOVE, 550f, time = 40)
            event(android.view.MotionEvent.ACTION_MOVE, 700f, time = 60)
            event(android.view.MotionEvent.ACTION_MOVE, 900f, time = 80)
            event(android.view.MotionEvent.ACTION_POINTER_UP or (1 shl android.view.MotionEvent.ACTION_POINTER_INDEX_SHIFT), 900f, time = 100)
            event(android.view.MotionEvent.ACTION_UP, 900f, 1, 120)
            check(scales.any { it > 1f }) { "First pinch did not change fixed-page scale" }
            check(turns == 0) { "Pinch accidentally turned the page" }
        }
    }

    private fun checkFixedSessionStress(root: File): Long {
        val application = targetContext.applicationContext as android.app.Application
        val positions = com.elearning.openbook.reader.FixedPageStore(targetContext)
        val logs = com.elearning.openbook.library.ReadingLogStore(targetContext)
        val owner = androidx.lifecycle.ViewModelStore()
        val id = "qa-stress-${java.util.UUID.randomUUID()}.pdf"
        val source = File(root, "stress-32.pdf")
        val pdf = android.graphics.pdf.PdfDocument()
        try {
            repeat(32) { number ->
                val page = pdf.startPage(android.graphics.pdf.PdfDocument.PageInfo.Builder(200, 300, number + 1).create())
                page.canvas.drawColor(android.graphics.Color.rgb(number * 7, number * 3, number * 5))
                pdf.finishPage(page)
            }
            source.outputStream().use(pdf::writeTo)
        } finally { pdf.close() }
        val item = com.elearning.openbook.model.BookItem(id, source.absolutePath, "Stress", "", format = BookFormat.PDF)
        lateinit var session: com.elearning.openbook.reader.FixedPageSession
        fun main(action: () -> Unit) { runOnMainSync { action() } }
        fun awaitReady(page: Int) {
            val deadline = android.os.SystemClock.uptimeMillis() + 10_000
            while (true) {
                var ready = false
                main {
                    session.failure?.let { throw AssertionError("Stress render failed", it) }
                    ready = !session.loading && session.index == page && session.isReady(page)
                }
                if (ready) return
                check(android.os.SystemClock.uptimeMillis() < deadline) { "Stress page $page timed out" }
                Thread.sleep(2)
            }
        }
        var maximum = 0L
        var descriptorsBefore = 0
        try {
            main {
                session = androidx.lifecycle.ViewModelProvider(owner, object : androidx.lifecycle.ViewModelProvider.Factory {
                    override fun <T : androidx.lifecycle.ViewModel> create(modelClass: Class<T>): T =
                        modelClass.cast(com.elearning.openbook.reader.FixedPageSession(application, positions, logs))!!
                })[com.elearning.openbook.reader.FixedPageSession::class.java]
                descriptorsBefore = File("/proc/self/fd").list().orEmpty().size
                session.start(item, 2560, 1600)
            }
            awaitReady(0)
            main {
                val frame = checkNotNull(session.bitmapFor(0))
                check(frame.getPixel(0, 0) == android.graphics.Color.WHITE) { "Curl letterbox must match white page paper" }
            }
            repeat(500) { turn ->
                val page = (turn + 1) % 32
                main { session.request(page) }
                awaitReady(page)
                main {
                    maximum = maxOf(maximum, session.retainedImageBytes())
                    check(maximum <= 48L * 1024 * 1024) { "Cache exceeded48MiB: $maximum" }
                }
                if (turn % 50 == 0) {
                    main { session.zoom() }
                    val deadline = android.os.SystemClock.uptimeMillis() + 10_000
                    while (true) {
                        var ready = false
                        main {
                            session.failure?.let { throw AssertionError("Stress zoom failed", it) }
                            ready = session.zoomImage != null
                            maximum = maxOf(maximum, session.retainedImageBytes())
                            check(maximum <= 48L * 1024 * 1024) { "Zoom cache exceeded48MiB: $maximum" }
                        }
                        if (ready) break
                        check(android.os.SystemClock.uptimeMillis() < deadline) { "Stress zoom timed out" }
                        Thread.sleep(2)
                    }
                    main {
                        val image = session.zoomImage
                        session.updateZoomScale(10f)
                        check(session.zoomScale == 4f && session.zoomImage === image)
                        session.updateZoomScale(1.75f)
                        check(session.zoomScale == 1.75f && session.zoomImage === image)
                        session.updateZoomScale(0f)
                        check(session.zoomScale == 1f && session.zoomImage == null)
                    }
                    awaitReady(page)
                }
            }
            main { session.close() }
            // Queue a reopen after close: the serial document worker must close the old descriptor first.
            main { session.start(item, 2560, 1600) }
            awaitReady(500 % 32)
            main { session.close() }
            Thread.sleep(50)
            main {
                check(session.retainedImageBytes() == 0L)
                check(File("/proc/self/fd").list().orEmpty().size <= descriptorsBefore + 2) { "PDF descriptors grew during stress" }
            }
            return maximum
        } finally {
            main { owner.clear() }
            positions.remove(id)
        }
    }
}
