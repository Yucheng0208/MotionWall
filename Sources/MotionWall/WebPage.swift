import AppKit
import MotionWallCore
import WebKit

extension Wallpaper {
    var webPage: MediaFile? {
        if case .media(let file) = source, file.kind == .web { return file }
        return nil
    }
    var isWeb: Bool { webPage != nil }
}

/// A web page that fills the wallpaper. Pausing swaps it for a picture of itself, and WebKit
/// then throttles the hidden page.
@MainActor
final class WebPageView: NSView, WKNavigationDelegate {
    let file: MediaFile
    let web: WKWebView
    private let still = CALayer()
    private var retry: Task<Void, Never>?
    private(set) var isLoaded = false

    var isLive = true {
        didSet { if isLive != oldValue { updateLiveness() } }
    }

    init(_ file: MediaFile, frame: NSRect) {
        self.file = file
        let configuration = WKWebViewConfiguration()
        configuration.mediaTypesRequiringUserActionForPlayback = []
        // WebKit has no public mute switch, so mute each element as it starts.
        let mute = "document.addEventListener('play', e => { e.target.muted = true }, true);"
        configuration.userContentController.addUserScript(
            WKUserScript(source: mute, injectionTime: .atDocumentStart, forMainFrameOnly: false))
        web = WKWebView(frame: CGRect(origin: .zero, size: frame.size), configuration: configuration)
        super.init(frame: frame)
        wantsLayer = true
        still.contentsGravity = .resizeAspectFill
        layer?.masksToBounds = true
        layer?.addSublayer(still)
        web.autoresizingMask = [.width, .height]
        web.navigationDelegate = self
        switch file.pageAppearance ?? .system {
        case .system: web.appearance = nil
        case .light: web.appearance = NSAppearance(named: .aqua)
        case .dark: web.appearance = NSAppearance(named: .darkAqua)
        }
        addSubview(web)
        load()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        still.frame = bounds
        CATransaction.commit()
    }

    func stop() {
        retry?.cancel()
        web.navigationDelegate = nil
        web.stopLoading()
    }

    private func load() {
        retry?.cancel()
        guard let address = file.address else { return }
        if address.isFileURL {
            web.loadFileURL(address, allowingReadAccessTo: address.deletingLastPathComponent())
        } else {
            web.load(URLRequest(url: address))
        }
    }

    /// The network is often not up yet right after login.
    private func loadLater() {
        retry?.cancel()
        retry = Task { [weak self] in
            try? await Task.sleep(for: .seconds(20))
            if !Task.isCancelled { self?.load() }
        }
    }

    private func updateLiveness() {
        if isLive {
            web.isHidden = false
            web.setAllMediaPlaybackSuspended(false)
            return
        }
        web.setAllMediaPlaybackSuspended(true)
        guard isLoaded else { return }
        web.takeSnapshot(with: nil) { [weak self] image, _ in
            guard let self, !self.isLive, let image else { return }
            self.still.contents = image
            self.web.isHidden = true
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isLoaded = true
        if !isLive { updateLiveness() }
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { loadLater() }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        // A redirect or a newer load cancels the old one; that is not a failure.
        if (error as NSError).code != NSURLErrorCancelled { loadLater() }
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { loadLater() }
}

/// Pictures of web pages for thumbnails and the still Lock Screen.
@MainActor
enum WebSnapshot {
    private static var cache: [MediaFile: (date: Date, image: CGImage)] = [:]

    static func image(of file: MediaFile) async -> CGImage? {
        if let hit = cache[file], hit.date.timeIntervalSinceNow > -300 { return hit.image }
        let size = NSScreen.main?.frame.size ?? CGSize(width: 1440, height: 900)
        let page = WebPageView(file, frame: CGRect(origin: .zero, size: size))
        // Never ordered in: it only gives the page a real backing scale.
        let window = NSWindow(contentRect: page.frame, styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.contentView = page
        defer {
            page.stop()
            window.close()
        }
        for _ in 0..<150 where !page.isLoaded {
            try? await Task.sleep(for: .milliseconds(100))
            if Task.isCancelled { return nil }
        }
        guard page.isLoaded else { return nil }
        try? await Task.sleep(for: .seconds(1)) // Let scripts draw the first view.
        guard let image = try? await page.web.takeSnapshot(configuration: nil),
              let picture = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        cache[file] = (Date(), picture)
        return picture
    }
}
