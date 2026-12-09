package com.elearning.openbook.formats
import org.junit.Assert.assertEquals
import org.junit.Test
class BookMarkupTest {
    @Test fun onlyInternalImagesAndFormattingReachHtmlImporter() {
        val source = "<head><link href='https://example.invalid/a.css'><style>p{background:url(x)}</style></head><body onload='bad()'><p>Hello <b>world</b></p><img src='https://example.invalid/x'><img src='resource00000.jpg' onerror='bad()'><script>bad()</script></body>"
        assertEquals("<div><p>Hello <b>world</b></p><img src=\"resource00000.jpg\"></div>", BookMarkup.sanitize(source, setOf("resource00000.jpg")))
    }
    @Test fun quotedBracketsAndUnicodeStayText() {
        assertEquals("<p>Tiếng Việt 😀 &amp; é</p>", BookMarkup.sanitize("<p title='>' style='url(x)'>Tiếng Việt 😀 &amp; é</p>", emptySet()))
    }
}
