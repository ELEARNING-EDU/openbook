import XCTest

@testable import EpubReader

final class BookMarkupTests: XCTestCase {
    func testOnlyInternalImageResourcesAndSafeFormattingReachHtmlImporter() {
        let source =
            "<head><link href='https://example.invalid/a.css'><style>p{background:url(https://example.invalid/x)}</style></head><body onload='bad()'><p>Hello <b>world</b></p><img src='https://example.invalid/x'><img src='resource00000.jpg' onerror='bad()'><script>bad()</script></body>"
        let result = BookMarkup.sanitize(source, resources: ["resource00000.jpg"])
        XCTAssertEqual(
            result, "<div><p>Hello <b>world</b></p><img src=\"resource00000.jpg\"></div>")
    }
    func testQuotedAngleBracketsAndUnicodeDoNotExposeAttributes() {
        let result = BookMarkup.sanitize(
            "<p title='>' style='url(x)'>Tiếng Việt 😀 &amp; é</p>", resources: [])
        XCTAssertEqual(result, "<p>Tiếng Việt 😀 &amp; é</p>")
    }
}
