import XCTest

@testable import EpubReader

final class FixedPageStoreTests: XCTestCase {
    func testPersistenceClampingAndIsolation() throws {
        let suite = "fixed-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set("old", forKey: "readerPositions")
        let first = FixedPageStore(defaults: defaults)
        first.save(bookID: "a", pageIndex: 99, pageCount: 100)
        first.toggleBookmark(bookID: "a", pageIndex: 99)
        let restored = FixedPageStore(defaults: defaults)
        XCTAssertEqual(restored.position(bookID: "a")?.pageIndex, 99)
        XCTAssertTrue(restored.isBookmarked(bookID: "a", pageIndex: 99))
        restored.save(bookID: "a", pageIndex: 99, pageCount: 2)
        XCTAssertEqual(restored.position(bookID: "a")?.pageIndex, 1)
        XCTAssertFalse(restored.isBookmarked(bookID: "a", pageIndex: 99))
        XCTAssertEqual(defaults.string(forKey: "readerPositions"), "old")
        restored.remove(bookID: "a")
        XCTAssertNil(FixedPageStore(defaults: defaults).position(bookID: "a"))
    }
}
