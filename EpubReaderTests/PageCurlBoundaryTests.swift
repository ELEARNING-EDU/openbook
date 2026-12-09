import UIKit
import XCTest

@testable import EpubReader

final class PageCurlBoundaryTests: XCTestCase {
    @MainActor
    private func book(count: Int) -> (PageCurlBook, UIPageViewController) {
        let book = PageCurlBook()
        let text = NSAttributedString(string: "A sentence to read aloud.")
        let range = NSRange(location: 0, length: text.length)
        let pages = (0..<count).map {
            PageContent(
                text: text, chapterTitle: "Chapter", chapterIndex: 0, range: range,
                columns: [range], pageNumber: $0 + 1, pageCount: count)
        }
        book.loadViewIfNeeded()
        book.apply(
            pages: pages, safeTop: 0, palette: ReaderTheme.defaultPalette, margin: 0,
            revision: 1, highlights: [], ttsHighlight: nil, ttsChapter: nil,
            selection: nil, selectionEditable: true, onTap: { _ in },
            onSelectionBegan: {}, onSelectionChanged: { _ in }, onSelectionCancel: {},
            onHighlightLongPress: { _ in }, onHandleMoved: { _, _ in },
            wordRange: { _, _ in nil }, draggedWordRange: { _, _, _ in nil },
            demoTapPoint: nil, demoFold: nil, demoLongPress: nil, demoLongPressAgain: nil)
        return (book, book.children.first as! UIPageViewController)
    }

    @MainActor
    func testLastPageHasNoPartialForwardSheet() throws {
        for count in [1, 3] {
            let (book, pager) = book(count: count)
            book.show(page: count - 1)
            let last = try XCTUnwrap(pager.viewControllers?.first)
            XCTAssertNil(
                book.pageViewController(pager, viewControllerAfter: last),
                "At the end of a double-sided curl, returning a back without a next front crashes UIKit"
            )
        }
    }

    @MainActor
    func testInteriorSheetAndReverseFromLastRemainReachable() throws {
        let (book, pager) = book(count: 3)
        book.show(page: 1)
        let middle = try XCTUnwrap(pager.viewControllers?.first)
        let back = try XCTUnwrap(book.pageViewController(pager, viewControllerAfter: middle))
        let last = try XCTUnwrap(book.pageViewController(pager, viewControllerAfter: back))
        XCTAssertEqual((last as? SheetSide)?.pageIndex, 2)
        let previousBack = try XCTUnwrap(book.pageViewController(pager, viewControllerBefore: last))
        let previous = try XCTUnwrap(
            book.pageViewController(pager, viewControllerBefore: previousBack))
        XCTAssertEqual((previous as? SheetSide)?.pageIndex, 1)
        book.show(page: 0)
        let first = try XCTUnwrap(pager.viewControllers?.first)
        XCTAssertNil(book.pageViewController(pager, viewControllerBefore: first))
    }
}
