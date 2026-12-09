import XCTest

@testable import EpubReader

final class BookProbeTests: XCTestCase {
    private var fixtures: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent(
            "Fixtures/book-formats")
    }
    func testNestedSectionKeepsTrailingTextInDocumentOrder() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(
            UUID().uuidString + ".fb2")
        defer { try? FileManager.default.removeItem(at: url) }
        try Data(
            "<FictionBook><body><section><p>BEFORE</p><section><p>CHILD</p></section><p>AFTER</p></section></body></FictionBook>"
                .utf8
        ).write(to: url)
        let chapters = try Fb2Reader.read(url: url).chapters.map {
            String(decoding: $0.html, as: UTF8.self)
        }
        XCTAssertEqual(chapters.count, 3)
        guard chapters.count == 3 else { return }
        XCTAssertTrue(chapters[0].contains("BEFORE"))
        XCTAssertTrue(chapters[1].contains("CHILD"))
        XCTAssertTrue(chapters[2].contains("AFTER"))
    }
    func testFb2CoverUsesDeclaredReferenceAndDoesNotInventAnIllustrationCover() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(
            UUID().uuidString + ".fb2")
        defer { try? FileManager.default.removeItem(at: url) }
        let xml =
            "<FictionBook xmlns:l=\"http://www.w3.org/1999/xlink\"><description><title-info><coverpage><image l:href=\"#cover\"/></coverpage></title-info></description><body><section><p>Text</p></section></body><binary id=\"illustration\">AQ==</binary><binary id=\"cover\">Ag==</binary></FictionBook>"
        try Data(xml.utf8).write(to: url)
        XCTAssertEqual(try BookDocuments.cover(url: url), Data([2]))
        try Data(
            xml.replacingOccurrences(
                of: "<coverpage><image l:href=\"#cover\"/></coverpage>", with: ""
            ).utf8
        ).write(to: url)
        XCTAssertNil(
            try BookDocuments.cover(url: url), "Body illustrations are not a declared cover")
    }
    func testContentDetection() throws {
        XCTAssertEqual(
            try BookProbe.inspect(url: fixtures.appendingPathComponent("sample.pdf")), .pdf)
        XCTAssertEqual(
            try BookProbe.inspect(url: fixtures.appendingPathComponent("sample.cbz")), .cbz)
        XCTAssertEqual(
            try BookProbe.inspect(url: fixtures.appendingPathComponent("sample.fb2")), .fb2)
    }
    func testNaturalOrderAndTraversal() throws {
        XCTAssertEqual(
            ["10.png", "2.png", "01.png"].sorted(by: NaturalPageOrder.less),
            ["01.png", "2.png", "10.png"])
        XCTAssertThrowsError(try ArchivePageIndex.entries(["../1.png"]))
        XCTAssertThrowsError(try ArchivePageIndex.entries(["a/1.png", "a/1.png"]))
    }
    func testFb2NestedChaptersAndEntities() throws {
        let raw = try Fb2Reader.read(url: fixtures.appendingPathComponent("sample.fb2"))
        XCTAssertEqual(raw.title, "Sách thử nghiệm")
        XCTAssertEqual(raw.author, "Minh An")
        XCTAssertEqual(raw.language, "vi")
        XCTAssertEqual(raw.chapters.count, 3)
        XCTAssertTrue(
            String(decoding: raw.chapters[0].html, as: UTF8.self).contains("Tiếng Việt 😀 é."))
        XCTAssertFalse(
            String(decoding: raw.chapters[0].html, as: UTF8.self).contains("Trang tiếp theo"))
        XCTAssertThrowsError(try Fb2Reader.read(url: fixtures.appendingPathComponent("xxe.fb2")))
    }
}
