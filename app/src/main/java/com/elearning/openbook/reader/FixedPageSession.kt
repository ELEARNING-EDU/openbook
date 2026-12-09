package com.elearning.openbook.reader

import android.app.Application
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.lifecycle.AndroidViewModel
import com.elearning.openbook.formats.*
import com.elearning.openbook.model.BookItem
import dagger.hilt.android.lifecycle.HiltViewModel
import android.os.Handler
import android.os.Looper
import java.io.File
import java.util.concurrent.Executors
import javax.inject.Inject

@HiltViewModel
class FixedPageSession @Inject constructor(
    application: Application,
    val store: FixedPageStore,
    val logStore: com.elearning.openbook.library.ReadingLogStore,
) : AndroidViewModel(application), CurlView.PageSource {
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    @Volatile private var document: FixedPageDocument? = null
    private var book: BookItem? = null
    @Volatile private var generation = 0
    private var viewport = PageSize(0, 0)
    private val frames = LinkedHashMap<Int, Bitmap>()
    var revision by mutableIntStateOf(0); private set
    var index by mutableIntStateOf(0); private set
    override var pageCount by mutableIntStateOf(0); private set
    var failure by mutableStateOf<Throwable?>(null); private set
    var loading by mutableStateOf(true); private set
    var zoomImage by mutableStateOf<Bitmap?>(null); private set
    var zoomScale by mutableFloatStateOf(1f); private set
    var bookmarked by mutableStateOf(false); private set
    override val scaleBitmapsToViewport: Boolean get() = true
    override fun bitmapFor(index: Int): Bitmap? = frames[index]
    override fun isReady(index: Int): Boolean = frames[index] != null
    /** Retained render cache only; call on the main thread, as with the UI state. */
    internal fun retainedImageBytes(): Long = frames.values.sumOf { it.allocationByteCount.toLong() } +
        (zoomImage?.allocationByteCount?.toLong() ?: 0L)

    fun start(item: BookItem, width: Int, height: Int) {
        if (width <= 0 || height <= 0) return
        val size = PageRenderSize.fit(PageSize(width, height), 1414, 1414)
        if (book?.id == item.id && viewport == size && document != null && !loading) return
        book = item; viewport = size
        index = store.position(item.id)?.pageIndex ?: 0
        val token = ++generation
        frames.clear(); zoomImage = null; zoomScale = 1f; pageCount = 0; loading = true; failure = null; revision++
        SpeechHolder.get(getApplication()).pause()
        worker.execute {
            try {
                document?.close()
                document = BookDocuments.openFixed(File(item.path), item.format)
                val count = document!!.pageCount
                main.post {
                    if (token != generation) return@post
                    pageCount = count; index = index.coerceIn(0, count - 1)
                    request(index)
                }
            } catch (e: Exception) { main.post { if (token == generation) { failure = e; loading = false } } }
        }
    }
    fun request(page: Int) {
        if (pageCount == 0) return
        val target = page.coerceIn(0, pageCount - 1)
        if (book == null) return
        zoomImage = null; zoomScale = 1f; failure = null; loading = frames[target] == null
        frames.keys.filter { kotlin.math.abs(it - target) > 1 && it != index }.forEach { frames.remove(it) }
        if (!loading) commit(target)
        val token = ++generation
        val size = viewport
        val order = listOf(target, target - 1, target + 1).filter { it in 0 until pageCount }
        for (p in order) {
            if (frames.containsKey(p)) continue
            worker.execute {
                if (token != generation) return@execute
                try {
                    val image = document?.render(p, size.width, size.height) ?: return@execute
                    val frame = Bitmap.createBitmap(size.width, size.height, Bitmap.Config.ARGB_8888)
                    frame.eraseColor(Color.WHITE)
                    val scale = minOf(size.width.toFloat() / image.width, size.height.toFloat() / image.height)
                    val w = image.width * scale; val h = image.height * scale
                    Canvas(frame).drawBitmap(image, null, RectF((size.width - w) / 2, (size.height - h) / 2,
                        (size.width + w) / 2, (size.height + h) / 2), Paint(Paint.FILTER_BITMAP_FLAG))
                    image.recycle()
                    main.post {
                        if (token != generation) return@post
                        frames[p] = frame
                        if (p == target) { loading = false; commit(target) }
                        revision++
                    }
                } catch (e: Exception) { main.post { if (token == generation) { failure = e; loading = false } } }
            }
        }
        revision++
    }
    private fun commit(page: Int) {
        val item = book ?: return
        index = page
        frames.keys.filter { kotlin.math.abs(it - page) > 1 }.forEach { frames.remove(it) }
        store.save(item.id, page, pageCount)
        bookmarked = store.position(item.id)?.bookmarks?.contains(page) == true
    }
    fun toggleBookmark() {
        val id = book?.id ?: return
        store.toggleBookmark(id, index)
        bookmarked = store.position(id)?.bookmarks?.contains(index) == true
    }
    fun zoom() {
        updateZoomScale(2f)
    }
    fun updateZoomScale(value: Float) {
        if (pageCount == 0 || loading) return
        val scale = value.coerceIn(1f, 4f)
        if (scale <= 1f) { leaveZoom(); return }
        val wasZooming = zoomScale > 1f
        zoomScale = scale
        if (wasZooming) return
        val token = ++generation
        val p = index
        // Drop neighboring frames before allocating a <=32 MiB zoom image. Current frame <=8 MiB.
        frames.keys.filter { it != p }.forEach { frames.remove(it) }
        worker.execute {
            try {
                val image = document?.render(p, 4096, 4096) ?: return@execute
                main.post { if (token == generation) { zoomImage = image; revision++ } }
            } catch (e: Exception) { main.post { if (token == generation) failure = e } }
        }
    }
    fun leaveZoom() { zoomScale = 1f; zoomImage = null; request(index) }
    fun close() {
        generation++; frames.clear(); zoomImage = null; zoomScale = 1f; book = null; pageCount = 0; loading = true
        worker.execute { document?.close(); document = null }
    }
    override fun onCleared() { close(); worker.shutdown() }
}
