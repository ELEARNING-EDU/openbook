import SwiftUI
import UIKit

struct FixedPageCurlPager: UIViewControllerRepresentable {
    @ObservedObject var session: FixedPageSession
    var onActivity: () -> Void
    var onTap: () -> Void = {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIViewController(context: Context) -> FixedPagePagerController {
        let host = FixedPagePagerController()
        let pager = host.pager
        pager.view.backgroundColor = .white
        pager.dataSource = context.coordinator
        pager.delegate = context.coordinator
        for case let pan as UIPanGestureRecognizer in pager.gestureRecognizers {
            pan.maximumNumberOfTouches = 1
        }
        return host
    }
    func updateUIViewController(_ host: FixedPagePagerController, context: Context) {
        let pager = host.pager
        context.coordinator.owner = self
        guard !context.coordinator.turning, let image = session.images[session.index] else {
            return
        }
        if (pager.viewControllers?.first as? Page)?.index != session.index {
            pager.setViewControllers(
                [context.coordinator.page(index: session.index, image: image)],
                direction: .forward, animated: false)
        }
        if let page = pager.viewControllers?.first as? Page {
            page.display(image: session.zoomImage ?? image, scale: session.zoomScale)
        }
        for gesture in pager.gestureRecognizers {
            gesture.isEnabled = !session.zoomed
        }
    }

    final class Page: UIViewController {
        let index: Int
        let image: CGImage
        init(index: Int, image: CGImage) {
            self.index = index
            self.image = image
            super.init(nibName: nil, bundle: nil)
        }
        required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
        var onScaleChanged: ((CGFloat) -> Void)?
        var onTap: (() -> Void)?
        override func loadView() {
            let scroll = FixedPageZoomScrollView(image: image)
            scroll.picture.isAccessibilityElement = true
            scroll.picture.accessibilityTraits = .image
            scroll.picture.accessibilityLabel = L10n.format("book.page", index + 1)
            scroll.onScaleChanged = { [weak self] in self?.onScaleChanged?($0) }
            scroll.onTap = { [weak self] in self?.onTap?() }
            view = scroll
        }
        func display(image: CGImage, scale: CGFloat) {
            (view as? FixedPageZoomScrollView)?.display(image: image, scale: scale)
        }
    }

    final class Coordinator: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate
    {
        var owner: FixedPageCurlPager
        var turning = false
        init(_ owner: FixedPageCurlPager) { self.owner = owner }
        func page(index: Int, image: CGImage) -> Page {
            let page = Page(index: index, image: image)
            page.onScaleChanged = { [weak self] scale in
                self?.owner.session.setZoomScale(scale)
                self?.owner.onActivity()
            }
            page.onTap = { [weak self] in self?.owner.onTap() }
            return page
        }
        func pageViewController(
            _ pageViewController: UIPageViewController,
            viewControllerBefore viewController: UIViewController
        ) -> UIViewController? { neighbor(viewController, -1) }
        func pageViewController(
            _ pageViewController: UIPageViewController,
            viewControllerAfter viewController: UIViewController
        ) -> UIViewController? { neighbor(viewController, 1) }
        private func neighbor(_ viewController: UIViewController, _ delta: Int) -> UIViewController?
        {
            guard let current = viewController as? Page else { return nil }
            let index = current.index + delta
            guard let image = owner.session.images[index] else { return nil }
            return page(index: index, image: image)
        }
        func pageViewController(
            _ pageViewController: UIPageViewController,
            willTransitionTo pendingViewControllers: [UIViewController]
        ) { turning = true }
        func pageViewController(
            _ pageViewController: UIPageViewController, didFinishAnimating finished: Bool,
            previousViewControllers: [UIViewController], transitionCompleted completed: Bool
        ) {
            turning = false
            if completed, let page = pageViewController.viewControllers?.first as? Page {
                owner.session.request(page.index)
                owner.onActivity()
            }
        }
    }
}

// UIKit's curl snapshots must be rebuilt after the final native viewport layout,
// including when Dynamic Type changes the space occupied by SwiftUI toolbars.
final class FixedPagePagerController: UIViewController {
    let pager = UIPageViewController(transitionStyle: .pageCurl, navigationOrientation: .horizontal)
    private var pageSize = CGSize.zero
    override func viewDidLoad() {
        super.viewDidLoad()
        addChild(pager)
        pager.view.frame = view.bounds
        pager.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(pager.view)
        pager.didMove(toParent: self)
    }
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard view.bounds.size != pageSize else { return }
        pageSize = view.bounds.size
        pager.view.frame = view.bounds
        if let page = pager.viewControllers?.first as? FixedPageCurlPager.Page {
            let replacement = FixedPageCurlPager.Page(index: page.index, image: page.image)
            replacement.onScaleChanged = page.onScaleChanged
            replacement.onTap = page.onTap
            pager.setViewControllers([replacement], direction: .forward, animated: false)
        }
    }
}

// Draw from current bounds instead of an intrinsic-sized UIImageView layer:
// curl snapshots can otherwise retain its old stretch after toolbar resizing.
final class FixedPageImageView: UIView {
    var image: CGImage { didSet { setNeedsDisplay() } }
    init(image: CGImage) {
        self.image = image
        super.init(frame: .zero)
        contentMode = .redraw
        isOpaque = true
        backgroundColor = .white
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    override func draw(_ rect: CGRect) {
        guard bounds.width > 0, bounds.height > 0 else { return }
        backgroundColor?.setFill()
        UIRectFill(bounds)
        let scale = min(bounds.width / CGFloat(image.width), bounds.height / CGFloat(image.height))
        let size = CGSize(
            width: CGFloat(image.width) * scale, height: CGFloat(image.height) * scale)
        UIImage(cgImage: image).draw(
            in: CGRect(
                x: (bounds.width - size.width) / 2, y: (bounds.height - size.height) / 2,
                width: size.width, height: size.height))
    }
}
