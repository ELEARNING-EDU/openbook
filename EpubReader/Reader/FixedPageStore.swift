import Foundation

struct FixedPagePosition: Codable {
    var schemaVersion = 1
    var pageIndex: Int
    var pageCount: Int
    var updatedAt: Date
    var bookmarks: Set<Int> = []
}
final class FixedPageStore {
    private let defaults: UserDefaults
    private let key = "fixedPageState"
    init(defaults: UserDefaults = .standard) { self.defaults = defaults }
    var all: [String: FixedPagePosition] {
        guard let bytes = defaults.data(forKey: key),
            let stored = try? JSONDecoder().decode([String: FixedPagePosition].self, from: bytes)
        else { return [:] }
        return stored.filter { $0.value.schemaVersion == 1 && $0.value.pageCount > 0 }
    }
    func position(bookID: String) -> FixedPagePosition? { all[bookID] }
    private func persist(_ values: [String: FixedPagePosition]) {
        if let data = try? JSONEncoder().encode(values) { defaults.set(data, forKey: key) }
    }
    func save(bookID: String, pageIndex: Int, pageCount: Int) {
        guard pageCount > 0 else { return }
        var values = all
        let bookmarks = values[bookID]?.bookmarks ?? []
        values[bookID] = FixedPagePosition(
            pageIndex: min(max(0, pageIndex), pageCount - 1), pageCount: pageCount,
            updatedAt: Date(), bookmarks: bookmarks.filter { $0 >= 0 && $0 < pageCount })
        persist(values)
    }
    func toggleBookmark(bookID: String, pageIndex: Int) {
        var values = all
        guard var position = values[bookID], pageIndex >= 0, pageIndex < position.pageCount else {
            return
        }
        if !position.bookmarks.insert(pageIndex).inserted { position.bookmarks.remove(pageIndex) }
        values[bookID] = position
        persist(values)
    }
    func isBookmarked(bookID: String, pageIndex: Int) -> Bool {
        all[bookID]?.bookmarks.contains(pageIndex) ?? false
    }
    func remove(bookID: String) {
        var values = all
        values[bookID] = nil
        persist(values)
    }
}
