package com.elearning.openbook.formats

/** Locale independent path ordering; numeric runs never overflow an integer. */
object NaturalPageOrder : Comparator<String> {
    override fun compare(a: String, b: String): Int {
        val x = a.lowercase(java.util.Locale.ROOT)
        val y = b.lowercase(java.util.Locale.ROOT)
        var i = 0
        var j = 0
        while (i < x.length && j < y.length) {
            if (x[i] in '0'..'9' && y[j] in '0'..'9') {
                val startX = i
                val startY = j
                while (i < x.length && x[i] in '0'..'9') i++
                while (j < y.length && y[j] in '0'..'9') j++
                val nx = x.substring(startX, i).trimStart('0').ifEmpty { "0" }
                val ny = y.substring(startY, j).trimStart('0').ifEmpty { "0" }
                val number = nx.length.compareTo(ny.length).takeIf { it != 0 } ?: nx.compareTo(ny)
                if (number != 0) return number
                val length = (i - startX).compareTo(j - startY)
                if (length != 0) return length
            } else {
                val compared = x[i].compareTo(y[j])
                if (compared != 0) return compared
                i++; j++
            }
        }
        val remaining = (x.length - i).compareTo(y.length - j)
        if (remaining != 0) return remaining
        val ax = a.toByteArray(Charsets.UTF_8)
        val bx = b.toByteArray(Charsets.UTF_8)
        for (k in 0 until minOf(ax.size, bx.size)) {
            val c = (ax[k].toInt() and 255).compareTo(bx[k].toInt() and 255)
            if (c != 0) return c
        }
        return ax.size.compareTo(bx.size)
    }
}

object ArchivePageIndex {
    fun openEntries(names: List<String>): List<String> {
        if (names.size > BookLimits.COUNT) throw BookImportException(BookImportError.TOO_LARGE)
        val seen = HashSet<String>()
        val pages = ArrayList<String>()
        for (name in names) {
            val path = name.replace('\\', '/')
            if (path.startsWith('/') || path.contains(':') || path.split('/').contains("..")) {
                throw BookImportException(BookImportError.CORRUPT)
            }
            val normal = path.split('/').filter { it.isNotEmpty() && it != "." }.joinToString("/")
            if (normal.isEmpty() || path.endsWith('/')) continue
            if (!seen.add(normal)) throw BookImportException(BookImportError.CORRUPT)
            if (path.split('/').any { it.startsWith('.') || it == "__MACOSX" }) continue
            if (normal.substringAfterLast('.').lowercase() in setOf("jpg", "jpeg", "png", "webp")) pages += name
        }
        if (pages.isEmpty()) throw BookImportException(BookImportError.UNSUPPORTED)
        return pages.sortedWith(NaturalPageOrder)
    }
}
