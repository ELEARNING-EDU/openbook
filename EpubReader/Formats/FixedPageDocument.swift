import CoreGraphics
import Foundation

protocol FixedPageDocument: AnyObject {
    var pageCount: Int { get }
    func pageSize(index: Int) throws -> CGSize
    func render(index: Int, widthPx: Int, heightPx: Int) throws -> CGImage
    func close()
}

enum PageRenderSize {
    static func fit(_ size: CGSize, width: Int, height: Int) throws -> (Int, Int) {
        guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0,
            width > 0, height > 0
        else { throw BookImportError.corrupt }
        var scale = min(Double(width) / size.width, Double(height) / size.height)
        scale = min(scale, 4096 / max(size.width, size.height))
        scale = min(scale, sqrt(8_000_000 / (size.width * size.height)))
        return (max(1, Int(floor(size.width * scale))), max(1, Int(floor(size.height * scale))))
    }
}
