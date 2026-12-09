import SwiftUI
import UIKit
import XCTest

@testable import EpubReader

final class FixedPagePagerLayoutTests: XCTestCase {
    @MainActor
    func testFixedReaderPagerUsesFullScreenBehindChrome() async throws {
        let book = BookItem(
            id: "viewport.pdf", url: URL(fileURLWithPath: "/viewport.pdf"), title: "Viewport",
            author: "")
        let host = UIHostingController(rootView: FixedPageReaderView(book: book))
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        window.rootViewController = host
        window.makeKeyAndVisible()
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }
        host.view.setNeedsLayout()
        host.view.layoutIfNeeded()
        try await Task.sleep(nanoseconds: 100_000_000)
        func pager(in controller: UIViewController) -> FixedPagePagerController? {
            if let found = controller as? FixedPagePagerController { return found }
            return controller.children.compactMap { pager(in: $0) }.first
        }
        let content = try XCTUnwrap(pager(in: host))
        let frame = content.view.convert(content.view.bounds, to: window)
        XCTAssertEqual(
            frame.minY, window.bounds.minY, accuracy: 1,
            "toolbar must float over the page, not reserve a header")
        XCTAssertEqual(
            frame.maxY, window.bounds.maxY, accuracy: 1,
            "footer must float over the page, not reserve a bottom band")
        XCTAssertEqual(frame.width, window.bounds.width, accuracy: 1)
    }

    @MainActor
    func testZoomKeepsNativeViewAndSynchronizesSliderAndPinchScale() throws {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 100, height: 150))
        let image = try XCTUnwrap(
            renderer.image { _ in
                UIColor.red.setFill()
                UIRectFill(CGRect(x: 0, y: 0, width: 100, height: 150))
            }.cgImage)
        let scroll = FixedPageZoomScrollView(image: image)
        scroll.frame = CGRect(x: 0, y: 0, width: 300, height: 450)
        scroll.layoutIfNeeded()
        let originalPicture = scroll.picture
        var observedScale: CGFloat = 1
        scroll.onScaleChanged = { observedScale = $0 }
        scroll.setZoomScale(1.5, animated: false)
        XCTAssertEqual(observedScale, 1.5, accuracy: 0.01)
        XCTAssertTrue(scroll.panGestureRecognizer.isEnabled)
        scroll.display(image: image, scale: 4)
        XCTAssertEqual(scroll.zoomScale, 4, accuracy: 0.01)
        XCTAssertTrue(originalPicture === scroll.picture)
        scroll.display(image: image, scale: 1)
        XCTAssertEqual(scroll.zoomScale, 1, accuracy: 0.01)
        XCTAssertFalse(
            scroll.panGestureRecognizer.isEnabled, "1x must yield horizontal drag back to curl")
    }

    @MainActor
    func testPageKeepsAspectAcrossToolbarResizeAndRestore() throws {
        let context = try XCTUnwrap(
            CGContext(
                data: nil, width: 200, height: 300, bitsPerComponent: 8, bytesPerRow: 800,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.setFillColor(UIColor.red.cgColor)
        context.fill(CGRect(x: 0, y: 0, width: 200, height: 300))
        let image = try XCTUnwrap(context.makeImage())
        let host = FixedPagePagerController()
        host.loadViewIfNeeded()
        host.pager.setViewControllers(
            [FixedPageCurlPager.Page(index: 0, image: image)], direction: .forward, animated: false)
        for size in [
            CGSize(width: 300, height: 600), CGSize(width: 300, height: 180),
            CGSize(width: 300, height: 600),
        ] {
            host.view.frame = CGRect(origin: .zero, size: size)
            host.view.setNeedsLayout()
            host.view.layoutIfNeeded()
            host.pager.view.layoutIfNeeded()
            let page = try XCTUnwrap(host.pager.viewControllers?.first as? FixedPageCurlPager.Page)
            page.view.frame = host.pager.view.bounds
            page.view.layoutIfNeeded()
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            let rendered = UIGraphicsImageRenderer(size: size, format: format).image { drawing in
                page.view.layer.render(in: drawing.cgContext)
            }
            let raster = try XCTUnwrap(rendered.cgImage)
            let pixels = try XCTUnwrap(raster.dataProvider?.data) as Data
            for (x, y) in [(0, 0), (raster.width - 1, raster.height - 1)] {
                let offset = y * raster.bytesPerRow + x * 4
                XCTAssertTrue(
                    (0..<3).allSatisfy { pixels[offset + $0] == 255 },
                    "Letterbox must use the same white paper as the page, with no gray bands")
            }
            // UIKit's bitmap channel order may vary, so identify saturated red
            // by its differing colour channels, then measure the fitted region.
            var minX = raster.width
            var minY = raster.height
            var maxX = -1
            var maxY = -1
            for y in 0..<raster.height {
                for x in 0..<raster.width {
                    let offset = y * raster.bytesPerRow + x * 4
                    let channels = [pixels[offset], pixels[offset + 1], pixels[offset + 2]]
                    if channels.max()! > 240 && channels.min()! < 10 {
                        minX = min(minX, x)
                        maxX = max(maxX, x)
                        minY = min(minY, y)
                        maxY = max(maxY, y)
                    }
                }
            }
            XCTAssertGreaterThan(maxX, minX)
            XCTAssertGreaterThan(maxY, minY)
            XCTAssertEqual(
                Double(maxX - minX + 1) / Double(maxY - minY + 1), 2.0 / 3.0, accuracy: 0.02)
            XCTAssertEqual(page.index, 0)
        }
    }
}
