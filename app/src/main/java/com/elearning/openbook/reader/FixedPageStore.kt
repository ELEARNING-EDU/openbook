package com.elearning.openbook.reader

import android.content.Context

data class FixedPageState(val pageIndex: Int, val pageCount: Int, val updatedAt: Long, val bookmarks: Set<Int> = emptySet()) {
    fun withPage(index: Int, count: Int, now: Long): FixedPageState = copy(
        pageIndex = index.coerceIn(0, count.coerceAtLeast(1) - 1), pageCount = count.coerceAtLeast(1), updatedAt = now,
        bookmarks = bookmarks.filter { it in 0 until count }.toSet(),
    )
    fun encode(): String = "1|$pageIndex|$pageCount|$updatedAt|${bookmarks.sorted().joinToString(",")}"
    companion object {
        fun decode(raw: String?): FixedPageState? {
            val parts = raw?.split('|') ?: return null
            if (parts.size != 5 || parts[0] != "1") return null
            val index = parts[1].toIntOrNull() ?: return null
            val count = parts[2].toIntOrNull()?.takeIf { it > 0 } ?: return null
            val now = parts[3].toLongOrNull() ?: return null
            return FixedPageState(index.coerceIn(0, count - 1), count, now,
                parts[4].split(',').mapNotNull { it.toIntOrNull() }.filter { it in 0 until count }.toSet())
        }
    }
}
class FixedPageStore(context: Context) {
    private val prefs = context.applicationContext.getSharedPreferences("fixed_page_state", Context.MODE_PRIVATE)
    fun position(bookId: String): FixedPageState? = FixedPageState.decode(prefs.getString(bookId, null))
    fun save(bookId: String, index: Int, count: Int) {
        val old = position(bookId) ?: FixedPageState(0, count, 0L)
        prefs.edit().putString(bookId, old.withPage(index, count, System.currentTimeMillis()).encode()).apply()
    }
    fun toggleBookmark(bookId: String, index: Int) {
        val old = position(bookId) ?: return
        val marks = old.bookmarks.toMutableSet()
        if (!marks.remove(index)) marks.add(index)
        prefs.edit().putString(bookId, old.copy(bookmarks = marks.filter { it in 0 until old.pageCount }.toSet()).encode()).apply()
    }
    fun remove(bookId: String) { prefs.edit().remove(bookId).apply() }
    fun all(): Map<String, ReadingPosition> = prefs.all.keys.mapNotNull { id ->
        position(id)?.let { id to ReadingPosition(it.pageIndex, it.pageCount, 0, 0, it.updatedAt) }
    }.toMap()
}
