import Foundation
import ImageIO

final class CbzPageDocument: FixedPageDocument {
    private let archive: BoundedZipReader
    private let pages: [BoundedZipReader.Entry]
    private var sizes: [CGSize] = []
    private var closed = false
    var pageCount: Int { pages.count }
    init(url: URL) throws {
        archive = try BoundedZipReader(url: url)
        do {
            let names = try ArchivePageIndex.entries(archive.entries.map(\.name))
            let byName = Dictionary(uniqueKeysWithValues: archive.entries.map { ($0.name, $0) })
            pages = try names.map { name in
                guard let entry = byName[name] else { throw BookImportError.corrupt }
                return entry
            }
            for page in pages {
                try autoreleasepool {
                    let data = try archive.data(page)
                    let source = try Self.source(data)
                    guard
                        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil)
                            as? [CFString: Any],
                        let w = properties[kCGImagePropertyPixelWidth] as? Int,
                        let h = properties[kCGImagePropertyPixelHeight] as? Int, w > 0, h > 0
                    else { throw BookImportError.corrupt }
                    guard Double(w) * Double(h) <= 100_000_000 else {
                        throw BookImportError.tooLarge
                    }
                    let orientation = properties[kCGImagePropertyOrientation] as? Int ?? 1
                    sizes.append(
                        (5...8).contains(orientation)
                            ? CGSize(width: h, height: w) : CGSize(width: w, height: h))
                }
            }
        } catch {
            archive.close()
            throw error
        }
    }
    private static func source(_ data: Data) throws -> CGImageSource {
        guard
            let source = CGImageSourceCreateWithData(
                data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
            CGImageSourceGetCount(source) == 1
        else { throw BookImportError.unsupportedCodec }
        return source
    }
    func pageSize(index: Int) throws -> CGSize {
        guard !closed, sizes.indices.contains(index) else { throw BookImportError.corrupt }
        return sizes[index]
    }
    func render(index: Int, widthPx: Int, heightPx: Int) throws -> CGImage {
        let (w, h) = try PageRenderSize.fit(
            pageSize(index: index), width: widthPx, height: heightPx)
        let source = try Self.source(archive.data(pages[index]))
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: max(w, h),
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else {
            throw BookImportError.corrupt
        }
        return image
    }
    func close() {
        closed = true
        archive.close()
    }
}
