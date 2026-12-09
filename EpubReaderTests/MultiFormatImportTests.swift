import XCTest

@testable import EpubReader

final class MultiFormatImportTests: XCTestCase {
    @MainActor
    func testAsyncImportPublishesCanonicalBook() async throws {
        let fixture = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("Fixtures/book-formats/sample.fb2")
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(
            UUID().uuidString)
        let suite = "async-formats-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer {
            try? FileManager.default.removeItem(at: directory)
            defaults.removePersistentDomain(forName: suite)
        }
        let store = LibraryStore(directory: directory, defaults: defaults, seedSample: false)
        let id = await store.importBookAsync(from: fixture)
        XCTAssertEqual(id, "sample.fb2")
        XCTAssertEqual(store.books.first?.title, "Sách thử nghiệm")
        XCTAssertFalse(store.importing)
    }
    @MainActor
    func testImportsFixedAndFb2AndPreservesOldFileWhenReplacementFails() throws {
        let fixtures = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("Fixtures/book-formats")
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(
            UUID().uuidString)
        let suite = "formats-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer {
            try? FileManager.default.removeItem(at: directory)
            defaults.removePersistentDomain(forName: suite)
        }
        let store = LibraryStore(directory: directory, defaults: defaults, seedSample: false)
        for file in ["sample.pdf", "sample.cbz", "sample.fb2"] {
            store.importBook(from: fixtures.appendingPathComponent(file))
            XCTAssertNil(store.importError)
        }
        XCTAssertEqual(store.books.count, 3)
        XCTAssertEqual(store.books.first { $0.id == "sample.fb2" }?.title, "Sách thử nghiệm")
        let old = try Data(contentsOf: directory.appendingPathComponent("sample.pdf"))
        let badDir = FileManager.default.temporaryDirectory.appendingPathComponent(
            UUID().uuidString)
        try FileManager.default.createDirectory(at: badDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: badDir) }
        let bad = badDir.appendingPathComponent("sample.pdf")
        try Data("broken".utf8).write(to: bad)
        store.importBook(from: bad)
        XCTAssertNotNil(store.importError)
        XCTAssertEqual(try Data(contentsOf: directory.appendingPathComponent("sample.pdf")), old)
    }
}
