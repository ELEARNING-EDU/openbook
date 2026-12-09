package com.elearning.openbook.formats

import com.elearning.openbook.reader.FixedPageState
import org.junit.Assert.*
import org.junit.Test

class FixedPageStateTest {
    @Test fun clampsReplacedBooksAndRoundTripsBookmarks() {
        val old = FixedPageState(99, 100, 123L, setOf(0, 99))
        assertEquals(old, FixedPageState.decode(old.encode()))
        val replacement = old.withPage(99, 2, 200L)
        assertEquals(1, replacement.pageIndex)
        assertEquals(setOf(0), replacement.bookmarks)
        assertNull(FixedPageState.decode("broken"))
    }
    @Test fun capsRenderAllocationAndPreservesAspectRatio() {
        val fitted = PageRenderSize.fit(PageSize(200, 300), 10000, 20000)
        assertTrue(fitted.width.toLong() * fitted.height <= 8_000_000)
        assertTrue(maxOf(fitted.width, fitted.height) <= 4096)
        assertEquals(2.0 / 3, fitted.width.toDouble() / fitted.height, 0.001)
    }
}
