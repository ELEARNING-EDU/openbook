package com.elearning.openbook.ui

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.background
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsDraggedAsState
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.Alignment
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.text.style.TextAlign
import com.elearning.openbook.reader.ReaderTheme
import androidx.compose.ui.viewinterop.AndroidView
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.Lifecycle
import com.elearning.openbook.R
import com.elearning.openbook.model.BookItem
import com.elearning.openbook.reader.CurlView
import com.elearning.openbook.reader.FixedPageSession
import com.elearning.openbook.reader.FixedPageView
import kotlinx.coroutines.delay

@Composable
fun FixedPageReaderScreen(book: BookItem, onBack: () -> Unit) {
    val session = androidx.lifecycle.viewmodel.compose.viewModel<FixedPageSession>(key = "fixed-${book.id}")
    val colors = shellColors()
    val context = LocalContext.current
    val lifecycle = LocalLifecycleOwner.current.lifecycle
    var viewport by remember { mutableStateOf(androidx.compose.ui.unit.IntSize.Zero) }
    var lastActivity by remember { mutableLongStateOf(android.os.SystemClock.elapsedRealtime()) }
    val log = remember(session) { session.logStore.load() }
    var seconds by remember { mutableIntStateOf(0) }
    DisposableEffect(session) { onDispose { session.logStore.save(log); session.close() } }
    LaunchedEffect(book.id, viewport) { session.start(book, viewport.width, viewport.height) }
    LaunchedEffect(book.id) {
        while (true) {
            delay(1000)
            if (!session.loading && session.failure == null && lifecycle.currentState.isAtLeast(Lifecycle.State.RESUMED) &&
                android.os.SystemClock.elapsedRealtime() - lastActivity < 300_000) {
                seconds++
                log.addSecond(System.currentTimeMillis(), listening = false)
                log.noteSession(java.time.LocalDate.now(), seconds, seconds == 1)
                if (seconds % 15 == 0) session.logStore.save(log)
            }
        }
    }
    BackHandler { if (session.zoomScale > 1f) session.leaveZoom() else onBack() }
    val revision = session.revision
    val seekZoomLabel = stringResource(R.string.book_zoom)
    val previousLabel = stringResource(R.string.reader_previous_page)
    val nextLabel = stringResource(R.string.reader_next_page)
    fun activity() { lastActivity = android.os.SystemClock.elapsedRealtime() }
    var chromeVisible by remember { mutableStateOf(true) }
    val zoomInteractions = remember { MutableInteractionSource() }
    val zoomDragging by zoomInteractions.collectIsDraggedAsState()
    val zoomPressed by zoomInteractions.collectIsPressedAsState()
    LaunchedEffect(lastActivity, chromeVisible, zoomDragging, zoomPressed) {
        if (chromeVisible && !zoomDragging && !zoomPressed) { delay(4500); chromeVisible = false }
    }
    Box(Modifier.fillMaxSize().background(ReaderTheme.Paper)) {
        Box(Modifier.fillMaxSize()
            .clipToBounds().onSizeChanged { viewport = it }) {
            AndroidView(factory = { CurlView(context) }, modifier = Modifier.fillMaxSize(), update = { view ->
                view.pageSource = session
                view.onZoomRequested = { session.zoom(); activity() }
                view.onFixedScaleChanged = { session.updateZoomScale(it); chromeVisible = true; activity() }
                view.setPageIndex(session.index)
                view.onPageChanged = { session.request(it); activity() }
                view.onPageTap = { _, _ -> chromeVisible = !chromeVisible; activity() }
                if (revision >= 0) view.invalidate()
            })
            if (session.zoomScale > 1f) {
                AndroidView(factory = { FixedPageView(context) }, modifier = Modifier.fillMaxSize(), update = {
                    it.image = session.zoomImage ?: session.bitmapFor(session.index)
                    it.scale = session.zoomScale
                    it.onScaleChanged = { scale -> session.updateZoomScale(scale); chromeVisible = true; activity() }
                    it.onClose = session::leaveZoom
                    it.onPageTap = { chromeVisible = !chromeVisible; activity() }
                    it.invalidate()
                })
            }
            if (session.loading) CircularProgressIndicator(Modifier.align(Alignment.Center))
            session.failure?.let { failure ->
                Column(Modifier.align(Alignment.Center).padding(24.dp)) {
                    Text(bookProblemText(failure), color = colors.ink)
                    TextButton(onClick = { session.start(book, viewport.width, viewport.height); session.request(session.index) }) { Text(stringResource(R.string.book_retry)) }
                }
            }
        }
        if (chromeVisible) {
            ProgressLine(fraction = if (session.pageCount == 0) 0f else (session.index + 1f) / session.pageCount)
        }
        Box(Modifier.fillMaxSize().safeDrawingPadding()) {
            Row(Modifier.fillMaxWidth().padding(top = 6.dp, start = 16.dp, end = 16.dp),
                verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.size(44.dp)) {
                    if (chromeVisible) ButtonPair { PairButton(onClick = onBack,
                        contentDescription = stringResource(R.string.reader_back)) { ChevronGlyph() } }
                }
                Text(book.title.uppercase(java.util.Locale.ROOT), Modifier.weight(1f).padding(horizontal = 10.dp), maxLines = 1,
                    overflow = TextOverflow.Ellipsis, textAlign = TextAlign.Center,
                    fontFamily = FontFamily.Serif, fontWeight = FontWeight.Bold, fontSize = 11.sp, color = ReaderTheme.InkSoft)
                Box(Modifier.size(44.dp)) {
                    if (chromeVisible) ButtonPair {
                        PairButton(onClick = { session.toggleBookmark(); activity() },
                            contentDescription = stringResource(if (session.bookmarked) R.string.reader_bookmark_remove else R.string.reader_bookmark_add)) {
                            BookmarkGlyph(filled = session.bookmarked)
                        }
                    }
                }
            }
            if (chromeVisible) {
                // Bare controls float over the page: no separate zoom toolbar or modal.
                Row(Modifier.align(Alignment.BottomCenter).padding(start = 16.dp, end = 16.dp, bottom = 42.dp)
                    .widthIn(max = 320.dp), verticalAlignment = Alignment.CenterVertically) {
                    PairButton(onClick = { session.updateZoomScale(session.zoomScale - 0.25f); activity() },
                        contentDescription = stringResource(R.string.book_zoom_out)) { MagnifyGlyph(plus = false) }
                    Slider(value = session.zoomScale, onValueChange = { session.updateZoomScale(it); activity() },
                        valueRange = 1f..4f, enabled = !session.loading && session.pageCount > 0,
                        interactionSource = zoomInteractions, onValueChangeFinished = { activity() },
                        modifier = Modifier.weight(1f).semantics { contentDescription = seekZoomLabel },
                        colors = SliderDefaults.colors(thumbColor = ReaderTheme.Accent, activeTrackColor = ReaderTheme.Accent,
                            inactiveTrackColor = ReaderTheme.Ink.copy(alpha = 0.15f)))
                    PairButton(onClick = { session.updateZoomScale(session.zoomScale + 0.25f); activity() },
                        contentDescription = stringResource(R.string.book_zoom_in)) { MagnifyGlyph(plus = true) }
                }
            }
            Row(Modifier.align(Alignment.BottomCenter).padding(bottom = 4.dp), verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.size(44.dp)) {
                    if (chromeVisible) PairButton(onClick = { session.request(session.index - 1); activity() }, contentDescription = previousLabel) { ChevronGlyph() }
                }
                Text("${session.index + 1} / ${session.pageCount}", color = ReaderTheme.InkSoft,
                    fontFamily = FontFamily.Serif, fontSize = 11.sp)
                Box(Modifier.size(44.dp)) {
                    if (chromeVisible) PairButton(onClick = { session.request(session.index + 1); activity() }, contentDescription = nextLabel) {
                        Box(Modifier.graphicsLayer { rotationZ = 180f }) { ChevronGlyph() }
                    }
                }
            }
        }
    }
}

@Composable
private fun MagnifyGlyph(plus: Boolean) {
    Box {
        SearchGlyph()
        Box(Modifier.offset(x = 2.7.dp, y = 2.7.dp).size(10.dp), contentAlignment = Alignment.Center) {
            if (plus) PlusGlyph(modifier = Modifier.size(8.dp)) else MinusGlyph(modifier = Modifier.size(8.dp))
        }
    }
}
