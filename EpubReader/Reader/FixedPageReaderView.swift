import SwiftUI
import UIKit

struct FixedPageReaderView: View {
    @ObservedObject private var settings = ReaderSettings.shared
    @StateObject private var session: FixedPageSession
    @State private var chromeVisible = true
    @State private var autoHideToken = 0
    @State private var adjustingZoom = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @Environment(\.displayScale) private var scale
    private let stats = ReadingStatsStore.shared
    private var palette: ReaderPalette { settings.palette }

    init(book: BookItem) {
        _session = StateObject(
            wrappedValue: FixedPageSession(book: book, progress: ReadingProgressStore.shared))
    }
    var body: some View {
        ZStack(alignment: .top) {
            palette.swiftPaper.ignoresSafeArea()
            GeometryReader { geometry in
                FixedPageCurlPager(session: session, onActivity: activity) {
                    chromeVisible.toggle()
                    autoHideToken += 1
                    stats.noteActivity(at: Date())
                }
                .id(session.viewportRevision)
                .onAppear { session.open(size: geometry.size, scale: scale) }
                .onChange(of: geometry.size) { _, size in
                    session.open(size: size, scale: scale)
                }
                .overlay {
                    if session.loading { ProgressView() }
                    if let error = session.error {
                        VStack {
                            Text(verbatim: error)
                            Button("book.retry") {
                                session.retry(size: geometry.size, scale: scale)
                            }
                        }
                        .padding(24).background(.regularMaterial)
                    }
                }
            }
            .ignoresSafeArea()

            if chromeVisible {
                Rectangle().fill(palette.swiftAccent.opacity(0.9))
                    .frame(height: 2)
                    .scaleEffect(
                        x: Double(session.index + 1) / Double(max(1, session.pageCount)),
                        anchor: .leading)
            }
            toolbar
                .padding(.horizontal, ReaderMetrics.hMargin)
                .padding(.top, ReaderMetrics.topButtonGap)
            VStack {
                Spacer()
                if chromeVisible {
                    zoomControls
                        .padding(.horizontal, ReaderMetrics.hMargin)
                        .padding(.bottom, ReaderMetrics.footerToControls)
                }
                Text(
                    verbatim: L10n.format("reader.pageFooter", session.index + 1, session.pageCount)
                )
                .font(.system(size: 11)).foregroundStyle(palette.swiftInkSoft)
                .frame(height: ReaderMetrics.footerHeight)
                .accessibilityLabel(Text("book.page.seek"))
                .accessibilityValue(
                    L10n.format("reader.pageFooter", session.index + 1, session.pageCount)
                )
                .accessibilityAdjustableAction { direction in
                    session.request(session.index + (direction == .increment ? 1 : -1))
                    activity()
                }
            }
            .padding(.bottom, ReaderMetrics.bottomInset)
            .ignoresSafeArea(edges: .bottom)
        }
        .foregroundStyle(palette.swiftInk)
        .tint(palette.swiftAccent)
        .task(id: autoHideToken) {
            guard !UserDefaults.standard.bool(forKey: "demoNoAutoHide") else { return }
            do {
                try await Task.sleep(for: .seconds(4.5))
                if !adjustingZoom { chromeVisible = false }
            } catch {}
        }
        .onAppear {
            SpeechController.shared.pause()
            if phase == .active { stats.startSession(at: Date()) }
        }
        .onChange(of: phase) { _, value in
            if value == .active {
                stats.startSession(at: Date())
            } else {
                stats.endSession(at: Date())
                session.trim()
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: UIApplication.didReceiveMemoryWarningNotification)
        ) { _ in session.trim() }
        .onDisappear {
            session.close()
            stats.endSession(at: Date())
        }
        .navigationBarHidden(true)
    }
    private var toolbar: some View {
        HStack(spacing: 10) {
            ReaderToolbarGroup(
                buttons: [
                    ReaderToolbarButton(symbol: "chevron.left", label: L10n.string("reader.back")) {
                        dismiss()
                    }
                ], palette: palette
            )
            .opacity(chromeVisible ? 1 : 0).allowsHitTesting(chromeVisible)
            Text(verbatim: session.book.title.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(palette.swiftInkSoft)
                .lineLimit(1).frame(maxWidth: .infinity)
            ReaderToolbarGroup(
                buttons: [
                    ReaderToolbarButton(
                        symbol: session.bookmarked ? "bookmark.fill" : "bookmark",
                        label: L10n.string(
                            session.bookmarked ? "reader.bookmark.remove" : "reader.bookmark.add")
                    ) {
                        session.toggleBookmark()
                        activity()
                    }
                ], palette: palette
            )
            .opacity(chromeVisible ? 1 : 0).allowsHitTesting(chromeVisible)
        }
    }
    private var zoomControls: some View {
        HStack(spacing: 10) {
            zoomButton("minus.magnifyingglass", label: "book.zoom.out", delta: -0.25)
            Slider(
                value: Binding(
                    get: { Double(session.zoomScale) },
                    set: {
                        session.setZoomScale(CGFloat($0))
                        activity()
                    }), in: 1...4,
                onEditingChanged: { editing in
                    adjustingZoom = editing
                    activity()
                }
            )
            .tint(.white)
            .colorMultiply(ReaderTheme.swiftAccent)
            .accessibilityLabel(Text("book.zoom"))
            .accessibilityValue("\(Int(session.zoomScale * 100))%")
            zoomButton("plus.magnifyingglass", label: "book.zoom.in", delta: 0.25)
        }
        .frame(maxWidth: 320)
        .foregroundStyle(ReaderTheme.swiftInk)
        .disabled(session.loading || session.error != nil)
    }
    private func zoomButton(_ symbol: String, label: String, delta: CGFloat) -> some View {
        Button {
            session.setZoomScale(session.zoomScale + delta)
            activity()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: ReaderMetrics.buttonIconSize, weight: .semibold))
                .frame(width: ReaderMetrics.buttonSize, height: ReaderMetrics.buttonSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(LocalizedStringKey(label)))
        .disabled(delta < 0 ? session.zoomScale <= 1 : session.zoomScale >= 4)
    }
    private func activity() {
        stats.noteActivity(at: Date())
        chromeVisible = true
        autoHideToken += 1
    }
}

struct BookReaderView: View {
    let book: BookItem
    var body: some View {
        if book.format.fixed { FixedPageReaderView(book: book) } else { ReaderView(book: book) }
    }
}
