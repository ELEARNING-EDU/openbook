import XCTest

@testable import EpubReader

final class KindleReaderTests: XCTestCase {
    private var fixtures: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent(
            "Fixtures/book-formats")
    }
    func testMobiPalmDocAndKf8UseTheTextEngine() throws {
        for name in ["sample.mobi", "palmdoc.mobi", "sample.azw3"] {
            let raw = try KindleReader.read(url: fixtures.appendingPathComponent(name))
            XCTAssertEqual(raw.title, "OpenBook sample")
            XCTAssertEqual(raw.chapters.count, 1)
            XCTAssertTrue(
                String(decoding: raw.chapters[0].html, as: UTF8.self).contains(
                    "OpenBook mobile format fixture."))
        }
        XCTAssertEqual(
            try BookProbe.inspect(url: fixtures.appendingPathComponent("sample.azw3")), .azw3)
        XCTAssertThrowsError(
            try KindleReader.read(url: fixtures.appendingPathComponent("protected.mobi")))
    }
    func testFixedLayoutAndCancelledNativeWorkAreRefused() throws {
        XCTAssertThrowsError(
            try KindleReader.read(url: fixtures.appendingPathComponent("fixed.azw3"))
        ) { error in
            guard case BookImportError.unsupportedLayout = error else {
                return XCTFail("Expected unsupported layout")
            }
        }
        let output = FileManager.default.temporaryDirectory.appendingPathComponent(
            UUID().uuidString)
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: output) }
        let code = fixtures.appendingPathComponent("sample.mobi").withUnsafeFileSystemRepresentation
        { source in
            output.withUnsafeFileSystemRepresentation { destination in
                ob_kindle_decode_controlled(source, destination, { _ in 1 }, nil)
            }
        }
        XCTAssertEqual(code, 6)
        XCTAssertTrue(try FileManager.default.contentsOfDirectory(atPath: output.path).isEmpty)
    }

    func testUpstreamHuffHybridPrefersKf8WithoutDuplicatingChapters() throws {
        let url = fixtures.appendingPathComponent("huff-hybrid.mobi")
        let raw = try KindleReader.read(url: url)
        XCTAssertEqual(raw.title, "Libmobi")
        XCTAssertEqual(raw.chapters.count, 2)
        XCTAssertTrue(raw.chapters.contains { !$0.images.isEmpty })
        XCTAssertEqual(try BookProbe.inspect(url: url), .azw3)
    }

}
