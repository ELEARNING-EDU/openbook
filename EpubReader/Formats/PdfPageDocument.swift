import Foundation
import PDFKit

final class PdfPageDocument: FixedPageDocument {
    private var document: PDFDocument?
    let pageCount: Int
    init(url: URL) throws {
        try BookLimits.check(url)
        guard let pdf = PDFDocument(url: url) else { throw BookImportError.corrupt }
        guard !pdf.isEncrypted && !pdf.isLocked else { throw BookImportError.protected }
        guard pdf.pageCount > 0 else { throw BookImportError.corrupt }
        guard pdf.pageCount <= BookLimits.count else { throw BookImportError.tooLarge }
        pageCount = pdf.pageCount
        document = pdf
    }
    private func page(_ index: Int) throws -> PDFPage {
        guard index >= 0, index < pageCount, let page = document?.page(at: index) else {
            throw BookImportError.corrupt
        }
        return page
    }
    func pageSize(index: Int) throws -> CGSize {
        let p = try page(index)
        let bounds = p.bounds(for: .cropBox)
        if abs(p.rotation) % 180 == 90 { return CGSize(width: bounds.height, height: bounds.width) }
        return bounds.size
    }
    func render(index: Int, widthPx: Int, heightPx: Int) throws -> CGImage {
        let p = try page(index)
        let (w, h) = try PageRenderSize.fit(
            pageSize(index: index), width: widthPx, height: heightPx)
        guard
            let context = CGContext(
                data: nil, width: w, height: h, bitsPerComponent: 8,
                bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
            let ref = p.pageRef
        else { throw BookImportError.corrupt }
        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: w, height: h))
        let size = try pageSize(index: index)
        context.scaleBy(x: CGFloat(w) / size.width, y: CGFloat(h) / size.height)
        context.concatenate(
            ref.getDrawingTransform(
                .cropBox, rect: CGRect(origin: .zero, size: size), rotate: 0,
                preserveAspectRatio: true))
        context.drawPDFPage(ref)
        guard let image = context.makeImage() else { throw BookImportError.corrupt }
        return image
    }
    func close() { document = nil }
}
