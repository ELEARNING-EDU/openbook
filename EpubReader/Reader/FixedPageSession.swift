import CoreGraphics
import Foundation
import SwiftUI

// The serial queue owns the document; the lock only invalidates work waiting on that queue.
private final class FixedPageWorker {
    let queue = DispatchQueue(label: "openbook.fixed-pages", qos: .userInitiated)
    var document: FixedPageDocument?
    private let lock = NSLock()
    private var generation = 0
    func invalidate() -> Int {
        lock.lock()
        defer { lock.unlock() }
        generation += 1
        return generation
    }
    func accepts(_ token: Int) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return token == generation
    }
}

@MainActor
final class FixedPageSession: ObservableObject {
    @Published private(set) var images: [Int: CGImage] = [:]
    @Published private(set) var pageCount = 0
    @Published private(set) var index = 0
    @Published private(set) var loading = true
    @Published private(set) var error: String?
    @Published private(set) var zoomImage: CGImage?
    @Published private(set) var zoomed = false
    @Published private(set) var zoomScale: CGFloat = 1
    @Published private(set) var bookmarked = false
    @Published private(set) var viewportRevision = 0
    let book: BookItem
    private let progress: ReadingProgressStore
    private let worker = FixedPageWorker()
    private let openDocument: (URL, BookFormat) throws -> FixedPageDocument
    private var generation = 0
    private var viewport = CGSize.zero
    private var isClosed = false
    init(
        book: BookItem, progress: ReadingProgressStore,
        openDocument: @escaping (URL, BookFormat) throws -> FixedPageDocument = {
            try BookDocuments.openFixed(url: $0, format: $1)
        }
    ) {
        self.openDocument = openDocument
        self.book = book
        self.progress = progress
        self.index = progress.fixed.position(bookID: book.id)?.pageIndex ?? 0
    }
    func open(size: CGSize, scale: CGFloat) {
        guard size.width > 0, size.height > 0 else { return }
        let pixels = CGSize(width: size.width * scale, height: size.height * scale)
        guard viewport != pixels || isClosed else { return }
        isClosed = false
        viewport = pixels
        zoomed = false
        zoomScale = 1
        zoomImage = nil
        generation = worker.invalidate()
        let token = generation
        images = [:]
        loading = true
        error = nil
        viewportRevision += 1
        let url = book.url
        let format = book.format
        let openDocument = self.openDocument
        let worker = self.worker
        worker.queue.async {
            guard worker.accepts(token) else { return }
            do {
                worker.document?.close()
                worker.document = try openDocument(url, format)
                let count = worker.document!.pageCount
                DispatchQueue.main.async {
                    guard token == self.generation, !self.isClosed else { return }
                    self.pageCount = count
                    self.request(self.index)
                }
            } catch {
                DispatchQueue.main.async {
                    if token == self.generation {
                        self.error = error.localizedDescription
                        self.loading = false
                    }
                }
            }
        }
    }
    func request(_ page: Int) {
        guard pageCount > 0, !isClosed else { return }
        let target = min(max(0, page), pageCount - 1)
        zoomed = false
        zoomScale = 1
        zoomImage = nil
        error = nil
        images = images.filter { abs($0.key - target) <= 1 || $0.key == index }
        loading = images[target] == nil
        if !loading { commit(target) }
        generation = worker.invalidate()
        let token = generation
        let requested =
            (try? PageRenderSize.fit(viewport, width: 1414, height: 1414)) ?? (800, 1200)
        for p in [target, target - 1, target + 1] where p >= 0 && p < pageCount && images[p] == nil
        {
            let worker = self.worker
            worker.queue.async {
                guard worker.accepts(token) else { return }
                do {
                    guard let document = worker.document else { return }
                    let image = try autoreleasepool {
                        try document.render(index: p, widthPx: requested.0, heightPx: requested.1)
                    }
                    DispatchQueue.main.async {
                        guard token == self.generation, !self.isClosed else { return }
                        self.images[p] = image
                        if p == target {
                            self.loading = false
                            self.commit(target)
                        }
                    }
                } catch {
                    DispatchQueue.main.async {
                        if token == self.generation {
                            self.error = error.localizedDescription
                            self.loading = false
                        }
                    }
                }
            }
        }
    }
    private func commit(_ page: Int) {
        index = page
        images = images.filter { abs($0.key - page) <= 1 }
        progress.objectWillChange.send()
        progress.fixed.save(bookID: book.id, pageIndex: page, pageCount: pageCount)
        bookmarked = progress.fixed.isBookmarked(bookID: book.id, pageIndex: page)
    }
    func toggleBookmark() {
        progress.fixed.toggleBookmark(bookID: book.id, pageIndex: index)
        bookmarked = progress.fixed.isBookmarked(bookID: book.id, pageIndex: index)
    }
    func setZoomScale(_ value: CGFloat) {
        guard value.isFinite, !loading, !isClosed else { return }
        let value = min(4, max(1, value))
        if value <= 1.01 {
            if zoomed { leaveZoom() }
        } else {
            if !zoomed { zoom() }
            zoomScale = value
        }
    }
    func zoom() {
        guard !loading, !zoomed else { return }
        zoomed = true
        zoomScale = 2
        zoomImage = nil
        images = images.filter { $0.key == index }
        generation = worker.invalidate()
        let token = generation
        let page = index
        let worker = self.worker
        worker.queue.async {
            guard worker.accepts(token) else { return }
            do {
                guard let document = worker.document else { return }
                let image = try document.render(index: page, widthPx: 4096, heightPx: 4096)
                DispatchQueue.main.async {
                    if token == self.generation, !self.isClosed { self.zoomImage = image }
                }
            } catch {
                DispatchQueue.main.async {
                    if token == self.generation { self.error = error.localizedDescription }
                }
            }
        }
    }
    func leaveZoom() { request(index) }
    func retry(size: CGSize, scale: CGFloat) {
        viewport = .zero
        open(size: size, scale: scale)
    }
    func close() {
        isClosed = true
        generation = worker.invalidate()
        images = [:]
        zoomImage = nil
        let worker = self.worker
        worker.queue.async {
            worker.document?.close()
            worker.document = nil
        }
    }
    func trim() { images = images.filter { $0.key == index } }
}
