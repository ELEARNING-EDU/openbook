import CoreGraphics
import XCTest

@testable import EpubReader

final class FixedPageSessionTests: XCTestCase {
    private final class DelayedDocument: FixedPageDocument {
        let pageCount = 3
        let secondPage = DispatchSemaphore(value: 0)
        private var held = false
        private let lock = NSLock()
        private var rendered: [Int] = []
        var renderedIndices: [Int] {
            lock.lock()
            defer { lock.unlock() }
            return rendered
        }
        func pageSize(index: Int) throws -> CGSize { CGSize(width: 20, height: 30) }
        func render(index: Int, widthPx: Int, heightPx: Int) throws -> CGImage {
            lock.lock()
            rendered.append(index)
            lock.unlock()
            if index == 1 && !held {
                held = true
                _ = secondPage.wait(timeout: .now() + 3)
            }
            let c = CGContext(
                data: nil, width: 20, height: 30, bitsPerComponent: 8, bytesPerRow: 80,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            return c.makeImage()!
        }
        func close() {}
    }
    @MainActor
    func testPendingAndClosedRendersCannotAdvanceProgress() async throws {
        let suite = "session-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let progress = ReadingProgressStore(defaults: defaults)
        let fake = DelayedDocument()
        let book = BookItem(
            id: "qa.pdf", url: URL(fileURLWithPath: "/qa.pdf"), title: "QA", author: "")
        let session = FixedPageSession(
            book: book, progress: progress, openDocument: { _, _ in fake })
        defer {
            fake.secondPage.signal()
            session.close()
        }
        session.open(size: CGSize(width: 200, height: 300), scale: 1)
        let deadline = Date().addingTimeInterval(2)
        while session.loading && Date() < deadline { try await Task.sleep(nanoseconds: 10_000_000) }
        XCTAssertFalse(session.loading)
        session.request(1)
        XCTAssertEqual(session.index, 0, "pending page must not replace displayed page")
        XCTAssertEqual(progress.fixed.position(bookID: book.id)?.pageIndex, 0)
        session.close()
        fake.secondPage.signal()
        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertFalse(fake.renderedIndices.contains(2), "closed session must skip queued prefetch")
        XCTAssertTrue(session.images.isEmpty, "closed session must discard pending completion")
        XCTAssertEqual(progress.fixed.position(bookID: book.id)?.pageIndex, 0)
    }
    @MainActor
    func testZoomScaleClampAndReturnToCurlKeepPageAndBookmark() async throws {
        let suite = "zoom-scale-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("Fixtures/book-formats/sample.pdf")
        let progress = ReadingProgressStore(defaults: defaults)
        let book = BookItem(id: "zoom.pdf", url: url, title: "Zoom", author: "")
        let session = FixedPageSession(book: book, progress: progress)
        defer { session.close() }
        session.open(size: CGSize(width: 300, height: 450), scale: 1)
        let deadline = Date().addingTimeInterval(3)
        while session.loading && Date() < deadline { try await Task.sleep(nanoseconds: 1_000_000) }
        session.toggleBookmark()
        session.setZoomScale(1.25)
        XCTAssertTrue(session.zoomed)
        XCTAssertEqual(session.zoomScale, 1.25)
        session.setZoomScale(100)
        XCTAssertEqual(session.zoomScale, 4)
        session.setZoomScale(.nan)
        XCTAssertEqual(session.zoomScale, 4)
        session.setZoomScale(1)
        XCTAssertFalse(session.zoomed)
        XCTAssertEqual(session.zoomScale, 1)
        XCTAssertEqual(session.index, 0)
        XCTAssertTrue(session.bookmarked)
        XCTAssertEqual(progress.fixed.position(bookID: book.id)?.pageIndex, 0)
        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertNil(session.zoomImage, "stale high resolution completion must not restore zoom")
    }

    @MainActor
    func testFiveHundredTurnsAndZoomStayWithinImageBudget() async throws {
        let suite = "stress-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("Fixtures/book-formats/sample.pdf")
        let progress = ReadingProgressStore(defaults: defaults)
        let book = BookItem(id: "stress.pdf", url: url, title: "Stress", author: "")
        let session = FixedPageSession(book: book, progress: progress)
        defer { session.close() }
        session.open(size: CGSize(width: 600, height: 900), scale: 2)
        for turn in 0..<500 {
            let target = turn % 2
            let deadline = Date().addingTimeInterval(3)
            while session.loading && Date() < deadline {
                try await Task.sleep(nanoseconds: 1_000_000)
            }
            XCTAssertNil(session.error)
            XCTAssertFalse(session.loading)
            session.request(target)
            while session.loading && Date() < deadline {
                try await Task.sleep(nanoseconds: 1_000_000)
            }
            XCTAssertEqual(session.index, target)
            XCTAssertLessThanOrEqual(session.images.count, 3)
            XCTAssertLessThanOrEqual(
                session.images.values.reduce(0) { $0 + $1.bytesPerRow * $1.height },
                48 * 1024 * 1024)
            session.trim()
        }
        session.zoom()
        let deadline = Date().addingTimeInterval(3)
        while session.zoomImage == nil && session.error == nil && Date() < deadline {
            try await Task.sleep(nanoseconds: 1_000_000)
        }
        let zoom = try XCTUnwrap(session.zoomImage)
        XCTAssertLessThanOrEqual(zoom.width * zoom.height, 8_000_000)
        XCTAssertLessThanOrEqual(max(zoom.width, zoom.height), 4096)
        let cacheBytes = session.images.values.reduce(0) { $0 + $1.bytesPerRow * $1.height }
        XCTAssertLessThanOrEqual(cacheBytes + zoom.bytesPerRow * zoom.height, 48 * 1024 * 1024)
        XCTAssertEqual(progress.fixed.position(bookID: book.id)?.pageIndex, 1)
    }

}
