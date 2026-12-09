import ImageIO
import UIKit
import XCTest

@testable import EpubReader

final class FixedPageDocumentTests: XCTestCase {
    private var fixtures: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent(
            "Fixtures/book-formats")
    }
    func testPdfPreservesPageGeometryAndCloses() throws {
        let pdf = try PdfPageDocument(url: fixtures.appendingPathComponent("sample.pdf"))
        XCTAssertEqual(pdf.pageCount, 2)
        XCTAssertEqual(try pdf.pageSize(index: 0), CGSize(width: 200, height: 300))
        let image = try pdf.render(index: 0, widthPx: 200, heightPx: 300)
        XCTAssertEqual(image.width, 200)
        XCTAssertEqual(image.height, 300)
        let pixels = try XCTUnwrap(image.dataProvider?.data) as Data
        XCTAssertEqual(
            Array(pixels.prefix(4)), [255, 0, 0, 255], "PDF source fills the entire first page")
        let scaled = try pdf.render(index: 0, widthPx: 600, heightPx: 900)
        let scaledPixels = try XCTUnwrap(scaled.dataProvider?.data) as Data
        XCTAssertEqual(
            Array(scaledPixels.prefix(4)), [255, 0, 0, 255], "PDF fills enlarged output")
        XCTAssertThrowsError(try pdf.render(index: 2, widthPx: 200, heightPx: 300))
        pdf.close()
        pdf.close()
        XCTAssertThrowsError(try pdf.render(index: 0, widthPx: 200, heightPx: 300))
        XCTAssertThrowsError(
            try PdfPageDocument(url: fixtures.appendingPathComponent("corrupt.pdf")))
    }
    func testCbzHasNaturalOrderAndBoundedRender() throws {
        let cbz = try CbzPageDocument(url: fixtures.appendingPathComponent("sample.cbz"))
        XCTAssertEqual(cbz.pageCount, 3)
        XCTAssertEqual(try cbz.pageSize(index: 0), CGSize(width: 20, height: 30))
        let image = try cbz.render(index: 0, widthPx: 10000, heightPx: 20000)
        XCTAssertLessThanOrEqual(image.width * image.height, 8_000_000)
        XCTAssertLessThanOrEqual(max(image.width, image.height), 4096)
        cbz.close()
        XCTAssertThrowsError(try cbz.render(index: 0, widthPx: 20, heightPx: 30))
    }

    func testCbzPreservesJpegOrientation() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let raster = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 30)).image { drawing in
            UIColor.red.setFill()
            drawing.fill(CGRect(x: 0, y: 0, width: 20, height: 30))
        }
        let bytes = NSMutableData()
        let destination = try XCTUnwrap(
            CGImageDestinationCreateWithData(bytes, "public.jpeg" as CFString, 1, nil))
        CGImageDestinationAddImage(
            destination, try XCTUnwrap(raster.cgImage),
            [kCGImagePropertyOrientation: 6] as CFDictionary)
        XCTAssertTrue(CGImageDestinationFinalize(destination))
        let jpeg = root.appendingPathComponent("01.jpg")
        try (bytes as Data).write(to: jpeg)
        let archive = root.appendingPathComponent("oriented.cbz")
        try StoredZipWriter.write([("01.jpg", jpeg)], to: archive)
        let document = try CbzPageDocument(url: archive)
        defer { document.close() }
        let size = try document.pageSize(index: 0)
        XCTAssertEqual(size.width / size.height, 1.5, accuracy: 0.001)
        let rendered = try document.render(index: 0, widthPx: 600, heightPx: 400)
        XCTAssertEqual(Double(rendered.width) / Double(rendered.height), 1.5, accuracy: 0.01)
    }
}
