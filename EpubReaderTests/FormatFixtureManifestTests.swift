import CryptoKit
import XCTest

final class FormatFixtureManifestTests: XCTestCase {
    func testRequiredFixturesExistAndMatchTheirRecordedBytes() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/book-formats")
        let manifest = try JSONSerialization.jsonObject(with: Data(contentsOf: root.appendingPathComponent("manifest.json"))) as? [[String: String]]
        let entries = try XCTUnwrap(manifest)
        XCTAssertGreaterThanOrEqual(entries.count, 9)
        for entry in entries {
            let name = try XCTUnwrap(entry["id"])
            let bytes = try Data(contentsOf: root.appendingPathComponent(name))
            let hash = SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
            XCTAssertEqual(hash, entry["sha256"], name)
        }
    }
}
