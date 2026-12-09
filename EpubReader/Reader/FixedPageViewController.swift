import UIKit

// The same scroll view stays under the fingers from 1x through 4x; replacing it
// at pinch-began would cancel the gesture and force a second pinch.
final class FixedPageZoomScrollView: UIScrollView, UIScrollViewDelegate {
    let picture: FixedPageImageView
    var onScaleChanged: ((CGFloat) -> Void)?
    var onTap: (() -> Void)?
    private var viewport = CGSize.zero
    private var applyingScale = false

    init(image: CGImage) {
        picture = FixedPageImageView(image: image)
        super.init(frame: .zero)
        minimumZoomScale = 1
        maximumZoomScale = 4
        bouncesZoom = false
        showsHorizontalScrollIndicator = false
        showsVerticalScrollIndicator = false
        contentInsetAdjustmentBehavior = .never
        backgroundColor = picture.backgroundColor
        delegate = self
        panGestureRecognizer.isEnabled = false
        addSubview(picture)
        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(toggleZoom))
        doubleTap.numberOfTapsRequired = 2
        addGestureRecognizer(doubleTap)
        let tap = UITapGestureRecognizer(target: self, action: #selector(pageTapped))
        tap.require(toFail: doubleTap)
        addGestureRecognizer(tap)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.size != viewport, bounds.width > 0, bounds.height > 0 else { return }
        viewport = bounds.size
        let scale = zoomScale
        applyingScale = true
        setZoomScale(1, animated: false)
        picture.frame = CGRect(origin: .zero, size: viewport)
        contentSize = viewport
        setZoomScale(scale, animated: false)
        applyingScale = false
    }
    func display(image: CGImage, scale: CGFloat) {
        picture.image = image
        guard abs(zoomScale - scale) > 0.01 else { return }
        applyingScale = true
        setZoomScale(scale, animated: false)
        applyingScale = false
        panGestureRecognizer.isEnabled = zoomScale > 1.01
    }
    func viewForZooming(in scrollView: UIScrollView) -> UIView? { picture }
    func scrollViewDidZoom(_ scrollView: UIScrollView) {
        panGestureRecognizer.isEnabled = zoomScale > 1.01
        if !applyingScale { onScaleChanged?(scrollView.zoomScale) }
    }
    @objc private func toggleZoom() {
        setZoomScale(zoomScale > 1.01 ? 1 : 2, animated: true)
    }
    @objc private func pageTapped() { onTap?() }
}
