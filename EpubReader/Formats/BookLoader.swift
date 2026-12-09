import Foundation

enum BookLoader {
    static func loadReflowable(url: URL, format: BookFormat) throws -> RawBook {
        switch format {
        case .epub: return try EpubArchiveReader.read(url: url)
        case .fb2: return try Fb2Reader.read(url: url)
        case .mobi, .azw3: return try KindleReader.read(url: url)
        default: throw BookImportError.unsupported
        }
    }
}
