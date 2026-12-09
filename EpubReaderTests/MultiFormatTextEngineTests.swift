import UIKit
import XCTest

@testable import EpubReader

final class MultiFormatTextEngineTests: XCTestCase {
    @MainActor
    func testNormalizedBooksKeepSearchSentenceAndRestyleAnchors() async throws {
        let fixtures = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("Fixtures/book-formats")
        for name in ["sample.fb2", "sample.mobi", "palmdoc.mobi", "sample.azw3"] {
            let model = ReaderViewModel()
            var style = ReaderCustom()
            let palette = ReaderTheme.defaultPalette
            model.updatePagination(for: CGSize(width: 390, height: 780), safeTop: 50, style: style)
            model.load(url: fixtures.appendingPathComponent(name), style: style, palette: palette)
            let deadline = Date().addingTimeInterval(5)
            while model.isLoading && Date() < deadline {
                try await Task.sleep(nanoseconds: 10_000_000)
            }
            XCTAssertFalse(model.isLoading, name)
            XCTAssertNil(model.errorMessage, name)
            XCTAssertFalse(model.pages.isEmpty, name)
            let hit = try XCTUnwrap(
                model.search(name.hasSuffix("fb2") ? "bien ca" : "mobile").first, name)
            let text = try XCTUnwrap(model.chapterText(at: hit.chapterIndex), name)
            XCTAssertLessThan(hit.offset, text.length, name)
            let sentences = model.allChapters()[hit.chapterIndex].sentences
            XCTAssertFalse(sentences.isEmpty, name)
            for sentence in sentences {
                XCTAssertLessThanOrEqual(NSMaxRange(sentence), text.length, name)
                XCTAssertGreaterThan(sentence.length, 0, name)
            }
            style.bodySize = 27
            model.restyle(style: style, palette: palette)
            model.updatePagination(for: CGSize(width: 780, height: 390), safeTop: 30, style: style)
            XCTAssertNotNil(
                model.pageIndex(forChapterOffset: hit.offset, chapter: hit.chapterIndex), name)
            XCTAssertEqual(
                model.search(name.hasSuffix("fb2") ? "bien ca" : "mobile").first?.offset,
                hit.offset, name)
            XCTAssertFalse(model.toc.isEmpty, name)
        }
    }
}
