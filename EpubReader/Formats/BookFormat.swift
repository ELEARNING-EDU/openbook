import Foundation

enum BookFormat: String, Codable, CaseIterable {
    case epub, pdf, mobi, azw3, cbz, fb2
    var fixed: Bool { self == .pdf || self == .cbz }
    static func of(_ url: URL) -> BookFormat? {
        BookFormat(rawValue: url.pathExtension.lowercased())
    }
}

enum BookImportError: Error, LocalizedError {
    case unsupported, corrupt, protected, tooLarge, unsupportedLayout, unsupportedCodec
    var errorDescription: String? {
        let suffix: String
        switch self {
        case .unsupported: suffix = "unsupported"
        case .corrupt: suffix = "corrupt"
        case .protected: suffix = "protected"
        case .tooLarge: suffix = "tooLarge"
        case .unsupportedLayout: suffix = "unsupportedLayout"
        case .unsupportedCodec: suffix = "unsupportedCodec"
        }
        return L10n.string("book.error.\(suffix)")
    }
}

enum BookLimits {
    static let input = 256 * 1024 * 1024
    static let entry = 64 * 1024 * 1024
    static let count = 10_000
    static func check(_ url: URL) throws {
        let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        guard size > 0 else { throw BookImportError.corrupt }
        guard size <= input else { throw BookImportError.tooLarge }
    }
}
