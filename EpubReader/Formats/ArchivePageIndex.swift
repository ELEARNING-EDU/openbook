import Foundation

enum NaturalPageOrder {
    static func less(_ a: String, _ b: String) -> Bool {
        let x = Array(a.lowercased().utf8)
        let y = Array(b.lowercased().utf8)
        var i = 0
        var j = 0
        while i < x.count && j < y.count {
            if (48...57).contains(x[i]) && (48...57).contains(y[j]) {
                let sx = i
                let sy = j
                while i < x.count && (48...57).contains(x[i]) { i += 1 }
                while j < y.count && (48...57).contains(y[j]) { j += 1 }
                var nx = Array(x[sx..<i])
                var ny = Array(y[sy..<j])
                while nx.count > 1 && nx.first == 48 { nx.removeFirst() }
                while ny.count > 1 && ny.first == 48 { ny.removeFirst() }
                if nx.count != ny.count { return nx.count < ny.count }
                if nx != ny { return nx.lexicographicallyPrecedes(ny) }
                if i - sx != j - sy { return i - sx < j - sy }
            } else {
                if x[i] != y[j] { return x[i] < y[j] }
                i += 1
                j += 1
            }
        }
        if x.count - i != y.count - j { return x.count - i < y.count - j }
        return a.utf8.lexicographicallyPrecedes(b.utf8)
    }
}

enum ArchivePageIndex {
    static func entries(_ names: [String]) throws -> [String] {
        guard names.count <= BookLimits.count else { throw BookImportError.tooLarge }
        var seen = Set<String>()
        var pages: [String] = []
        for name in names {
            let path = name.replacingOccurrences(of: "\\", with: "/")
            let components = path.split(separator: "/").map(String.init)
            guard !path.hasPrefix("/"), !path.contains(":"), !components.contains("..") else {
                throw BookImportError.corrupt
            }
            let normal = components.filter { $0 != "." }.joined(separator: "/")
            if normal.isEmpty || path.hasSuffix("/") { continue }
            guard seen.insert(normal).inserted else { throw BookImportError.corrupt }
            if components.contains(where: { $0.hasPrefix(".") || $0 == "__MACOSX" }) { continue }
            if ["png", "jpg", "jpeg", "webp"].contains(
                (normal as NSString).pathExtension.lowercased())
            {
                pages.append(name)
            }
        }
        guard !pages.isEmpty else { throw BookImportError.unsupported }
        return pages.sorted(by: NaturalPageOrder.less)
    }
}
