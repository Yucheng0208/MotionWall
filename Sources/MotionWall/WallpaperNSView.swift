import AppKit
import AVFoundation
import MotionWallCore
import SwiftUI

enum PlaybackMode: Equatable {
    case playing, paused
    /// Seconds, or an image index for a dynamic HEIC.
    case still(Double)
}

private extension Scaling {
    var contentsGravity: CALayerContentsGravity {
        switch self {
        case .fill: return .resizeAspectFill
        case .fit: return .resizeAspect
        case .stretch: return .resize
        case .center: return .center
        }
    }
    var videoGravity: AVLayerVideoGravity {
        switch self {
        case .fill: return .resizeAspectFill
        case .fit, .center: return .resizeAspect
        case .stretch: return .resize
        }
    }
}

/// Plays one file inside a layer.
@MainActor
final class MediaPlayer {
    let layer = CALayer()
    private let imageLayer = CALayer()
    private let file: MediaFile
    private let frames: FrameSource
    private var mode: PlaybackMode?
    private var scaling: Scaling = .fill
    private var coordinate = Coordinate(latitude: 0, longitude: 0)

    private var player: AVQueuePlayer?
    private var looper: AVPlayerLooper?
    private var playerLayer: AVPlayerLayer?
    private var readyObservation: NSKeyValueObservation?
    private var videoPixels: CGSize?
    private var task: Task<Void, Never>?
    private var frameIndex = 0

    init(_ file: MediaFile) {
        self.file = file
        frames = FrameSource(file)
        layer.masksToBounds = true
        layer.addSublayer(imageLayer)
    }

    func update(mode: PlaybackMode, scaling: Scaling, coordinate: Coordinate) {
        self.scaling = scaling
        let moved = self.coordinate != coordinate && file.kind == .dynamicHEIC
        self.coordinate = coordinate
        guard mode != self.mode || moved else { return }
        self.mode = mode
        task?.cancel()
        task = nil

        if case .still(let seconds) = mode {
            // Free the decoder entirely: that is what saves the power.
            task = Task { [weak self, frames] in
                let image = await frames.image(at: seconds)
                guard !Task.isCancelled, let self else { return }
                if let image { self.show(image) }
                self.removePlayer()
            }
            return
        }
        switch file.kind {
        case .video:
            makePlayer()
            if mode == .playing { player?.play() } else { player?.pause() }
        case .animatedImage:
            animate(once: mode == .paused)
        case .dynamicHEIC:
            followSchedule()
        case .web:
            break // Shown by WebPageView, never by a layer.
        case .image:
            task = Task { [weak self, frames] in
                if let image = await frames.frame(0), !Task.isCancelled { self?.show(image) }
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
        mode = nil
        removePlayer()
    }

    /// `rect` is in y-up layer coordinates.
    func layout(_ rect: CGRect, rotation: Double, cornerRadius: Double, backingScale: CGFloat) {
        layer.bounds = CGRect(origin: .zero, size: rect.size)
        layer.position = CGPoint(x: rect.midX, y: rect.midY)
        layer.cornerRadius = min(rect.width, rect.height) * CGFloat(cornerRadius)
        layer.setAffineTransform(CGAffineTransform(rotationAngle: CGFloat(-rotation * Double.pi / 180)))

        imageLayer.frame = layer.bounds
        imageLayer.contentsScale = backingScale
        imageLayer.contentsGravity = scaling.contentsGravity

        guard let playerLayer else { return }
        playerLayer.videoGravity = scaling.videoGravity
        if scaling == .center, let videoPixels {
            let points = CGSize(width: videoPixels.width / backingScale, height: videoPixels.height / backingScale)
            playerLayer.frame = Geometry.contentRect(content: points, container: rect.size, scaling: .center)
        } else {
            playerLayer.frame = layer.bounds
        }
    }

    private func show(_ image: CGImage) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        imageLayer.contents = image
        CATransaction.commit()
    }

    private func animate(once: Bool) {
        task = Task { [weak self, frames] in
            let count = await frames.frameCount
            guard count > 0 else { return }
            let clock = ContinuousClock()
            var deadline = clock.now
            while !Task.isCancelled {
                guard let index = self?.frameIndex else { return }
                let image = await frames.frame(index)
                guard !Task.isCancelled else { return }
                if let image { self?.show(image) }
                if once { return }
                // Decoding time counts towards the delay; after a stall, continue instead of rushing.
                let delay = await frames.delay(index)
                deadline = max(deadline.advanced(by: .seconds(delay)), clock.now)
                try? await clock.sleep(until: deadline)
                guard !Task.isCancelled else { return }
                self?.frameIndex = (index + 1) % count
            }
        }
    }

    private func followSchedule() {
        task = Task { [weak self, frames, coordinate] in
            while !Task.isCancelled {
                if let image = await frames.scheduledImage(coordinate), !Task.isCancelled { self?.show(image) }
                try? await Task.sleep(for: .seconds(30))
                if self == nil { return }
            }
        }
    }

    private func makePlayer() {
        guard player == nil else { return }
        let item = AVPlayerItem(url: file.url)
        let player = AVQueuePlayer()
        player.isMuted = true
        player.preventsDisplaySleepDuringVideoPlayback = false
        looper = AVPlayerLooper(player: player, templateItem: item)
        let playerLayer = AVPlayerLayer(player: player)
        playerLayer.frame = layer.bounds
        layer.addSublayer(playerLayer)
        self.player = player
        self.playerLayer = playerLayer
        // Keep the still picture underneath until video can cover it, so there is no black flash.
        readyObservation = playerLayer.observe(\.isReadyForDisplay, options: [.new]) { [weak self] _, change in
            guard change.newValue == true else { return }
            Task { @MainActor [weak self] in
                if self?.playerLayer != nil { self?.imageLayer.contents = nil }
            }
        }
        if videoPixels == nil {
            Task { [weak self, url = file.url] in
                guard let track = try? await AVURLAsset(url: url).loadTracks(withMediaType: .video).first,
                      let (size, transform) = try? await track.load(.naturalSize, .preferredTransform) else { return }
                let turned = size.applying(transform)
                self?.videoPixels = CGSize(width: abs(turned.width), height: abs(turned.height))
                (self?.layer.superlayer?.delegate as? NSView)?.needsLayout = true
            }
        }
    }

    private func removePlayer() {
        readyObservation = nil
        looper?.disableLooping()
        looper = nil
        player?.pause()
        player?.removeAllItems()
        player = nil
        playerLayer?.removeFromSuperlayer()
        playerLayer = nil
    }
}

/// Shows a wallpaper; used by both the desktop windows and the in-app previews.
@MainActor
final class WallpaperNSView: NSView {
    private struct Slot {
        var cell: CollageCell
        var player: MediaPlayer
    }
    private var slots: [Slot] = []
    private var overlay: MediaPlayer?
    private var overlayFile: MediaFile?
    private var page: WebPageView?

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.masksToBounds = true
        layer?.backgroundColor = .black
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func show(_ wallpaper: Wallpaper, decision: PlaybackDecision, coordinate: Coordinate) {
        var mode: PlaybackMode = decision == .play ? .playing : .paused
        var photo: MediaFile?
        if decision == .powerSave {
            switch wallpaper.powerStill {
            case .currentFrame: mode = .paused
            case .frame(let seconds): mode = .still(seconds)
            case .photo(let file):
                photo = file
                mode = .still(0)
            }
        }

        let cells: [CollageCell]
        var background = RGB.black
        switch wallpaper.source {
        case .media(let file) where file.kind == .web:
            cells = []
            showPage(file, live: decision == .play)
        case .media(let file):
            cells = [CollageCell(id: wallpaper.id, media: file, frame: .full, scaling: wallpaper.scaling)]
        case .collage(let collage):
            cells = collage.cells
            background = collage.background
        }
        if !wallpaper.isWeb { removePage() }
        layer?.backgroundColor = CGColor(srgbRed: background.red, green: background.green, blue: background.blue, alpha: 1)

        var old = Dictionary(slots.map { ($0.cell.id, $0) }, uniquingKeysWith: { first, _ in first })
        slots = cells.map { cell in
            if let slot = old[cell.id], slot.cell.media == cell.media {
                old[cell.id] = nil
                return Slot(cell: cell, player: slot.player)
            }
            return Slot(cell: cell, player: MediaPlayer(cell.media))
        }
        for slot in old.values {
            slot.player.stop()
            slot.player.layer.removeFromSuperlayer()
        }
        for (index, slot) in slots.enumerated() {
            if slot.player.layer.superlayer == nil { layer?.addSublayer(slot.player.layer) }
            slot.player.layer.zPosition = CGFloat(index)
            slot.player.update(mode: mode, scaling: slot.cell.scaling, coordinate: coordinate)
        }

        if photo != overlayFile {
            overlay?.stop()
            overlay?.layer.removeFromSuperlayer()
            overlay = photo.map(MediaPlayer.init)
            overlayFile = photo
            if let overlay {
                overlay.layer.backgroundColor = .black
                overlay.layer.zPosition = 10_000
                layer?.addSublayer(overlay.layer)
            }
        }
        overlay?.update(mode: .playing, scaling: .fill, coordinate: coordinate)
        needsLayout = true
    }

    private func showPage(_ file: MediaFile, live: Bool) {
        if page?.file != file {
            removePage()
            let new = WebPageView(file, frame: bounds)
            new.autoresizingMask = [.width, .height]
            addSubview(new)
            page = new
        }
        page?.isLive = live
    }

    private func removePage() {
        page?.stop()
        page?.removeFromSuperview()
        page = nil
    }

    func stop() {
        slots.forEach { $0.player.stop() }
        overlay?.stop()
        removePage()
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let scale = window?.backingScaleFactor ?? 2
        for slot in slots {
            let r = Geometry.rect(slot.cell.frame, in: bounds.size)
            slot.player.layout(CGRect(x: r.minX, y: bounds.height - r.maxY, width: r.width, height: r.height),
                               rotation: slot.cell.rotation, cornerRadius: slot.cell.cornerRadius, backingScale: scale)
        }
        overlay?.layout(bounds, rotation: 0, cornerRadius: 0, backingScale: scale)
        CATransaction.commit()
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        needsLayout = true
    }
}

struct WallpaperPreview: NSViewRepresentable {
    var wallpaper: Wallpaper
    var decision: PlaybackDecision = .play
    var coordinate: Coordinate

    func makeNSView(context: Context) -> WallpaperNSView { WallpaperNSView(frame: .zero) }
    func updateNSView(_ view: WallpaperNSView, context: Context) {
        view.show(wallpaper, decision: decision, coordinate: coordinate)
    }
    static func dismantleNSView(_ view: WallpaperNSView, coordinator: ()) { view.stop() }
}
