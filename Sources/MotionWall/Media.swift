import AppKit
import AVFoundation
import ImageIO
import MotionWallCore
import UniformTypeIdentifiers

enum AppFolders {
    static let support = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/MotionWall", isDirectory: true)
    static let media = support.appendingPathComponent("Media", isDirectory: true)
    static let lockScreen = support.appendingPathComponent("LockScreen", isDirectory: true)
    static let backups = support.appendingPathComponent("Backups", isDirectory: true)

    static func create() throws {
        for url in [media, lockScreen, backups] {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
    }
}

extension MediaFile {
    var url: URL { address ?? AppFolders.media.appendingPathComponent(fileName) }
}

struct Coordinate: Equatable, Sendable {
    var latitude: Double
    var longitude: Double
}

struct UnsupportedFile: Error {
    let name: String
}

enum Media {
    static let openTypes: [UTType] = [.movie, .image]

    /// Checks that macOS can read the file, then copies it (an instant clone on APFS).
    static func importFile(_ source: URL) async throws -> MediaFile {
        guard let kind = await kind(of: source) else { throw UnsupportedFile(name: source.lastPathComponent) }
        try AppFolders.create()
        let name = UUID().uuidString + (source.pathExtension.isEmpty ? "" : "." + source.pathExtension.lowercased())
        try FileManager.default.copyItem(at: source, to: AppFolders.media.appendingPathComponent(name))
        return MediaFile(kind: kind, fileName: name)
    }

    static func kind(of url: URL) async -> MediaKind? {
        if let source = CGImageSourceCreateWithURL(url as CFURL, nil), CGImageSourceGetCount(source) > 0,
           let type = CGImageSourceGetType(source) as String? {
            let animated = [UTType.gif.identifier, UTType.png.identifier]
            if CGImageSourceGetCount(source) > 1 {
                if animated.contains(type) { return .animatedImage }
                if schedule(of: source) != nil { return .dynamicHEIC }
            }
            return .image
        }
        let asset = AVURLAsset(url: url)
        guard (try? await asset.load(.isPlayable)) == true,
              let tracks = try? await asset.loadTracks(withMediaType: .video), !tracks.isEmpty else { return nil }
        return .video
    }

    static func schedule(of source: CGImageSource) -> HEICSchedule? {
        guard let metadata = CGImageSourceCopyMetadataAtIndex(source, 0, nil),
              let tags = CGImageMetadataCopyTags(metadata) as? [CGImageMetadataTag] else { return nil }
        for tag in tags {
            guard (CGImageMetadataTagCopyPrefix(tag) as String?) == "apple_desktop",
                  let name = CGImageMetadataTagCopyName(tag) as String?,
                  let value = CGImageMetadataTagCopyValue(tag) as? String,
                  let schedule = HEICSchedule(tag: name, base64: value) else { continue }
            return schedule
        }
        return nil
    }

    static func scheduledIndex(of source: CGImageSource, coordinate: Coordinate) -> Int {
        schedule(of: source)?.imageIndex(date: Date(), latitude: coordinate.latitude,
                                         longitude: coordinate.longitude, isDark: systemIsDark) ?? 0
    }

    /// The system setting, not the app's own appearance override.
    static var systemIsDark: Bool {
        UserDefaults.standard.string(forKey: "AppleInterfaceStyle") == "Dark"
    }

    /// Decodes now (not lazily while drawing) and applies the EXIF orientation.
    static func image(from source: CGImageSource, index: Int, maxPixel: Int = 8192) -> CGImage? {
        let count = CGImageSourceGetCount(source)
        guard count > 0 else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, min(max(index, 0), count - 1), options as CFDictionary)
    }

    static func delays(of source: CGImageSource) -> [Double] {
        (0..<CGImageSourceGetCount(source)).map { index in
            guard let all = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any] else { return 0.1 }
            let gif = all[kCGImagePropertyGIFDictionary] as? [CFString: Any]
            let png = all[kCGImagePropertyPNGDictionary] as? [CFString: Any]
            let delay = (gif?[kCGImagePropertyGIFUnclampedDelayTime] as? Double)
                ?? (gif?[kCGImagePropertyGIFDelayTime] as? Double)
                ?? (png?[kCGImagePropertyAPNGUnclampedDelayTime] as? Double)
                ?? (png?[kCGImagePropertyAPNGDelayTime] as? Double) ?? 0.1
            // Same rule as browsers: near-zero delays mean "unspecified".
            return delay < 0.011 ? 0.1 : delay
        }
    }

    /// Length in seconds, or the last image index for a dynamic HEIC.
    static func length(of file: MediaFile) async -> Double {
        switch file.kind {
        case .image, .web: return 0
        case .video:
            let seconds = (try? await AVURLAsset(url: file.url).load(.duration).seconds) ?? 0
            return seconds.isFinite ? seconds : 0
        case .animatedImage, .dynamicHEIC:
            guard let source = CGImageSourceCreateWithURL(file.url as CFURL, nil) else { return 0 }
            return file.kind == .dynamicHEIC ? Double(CGImageSourceGetCount(source) - 1) : delays(of: source).reduce(0, +)
        }
    }
}

/// Decodes one file's frames off the main thread.
actor FrameSource {
    let file: MediaFile
    private let source: CGImageSource?
    private let generator: AVAssetImageGenerator?
    private let delays: [Double]
    private var length: Double?
    private var cached: (index: Int, image: CGImage)?

    init(_ file: MediaFile) {
        self.file = file
        if file.kind == .web {
            source = nil
            delays = []
            generator = nil
        } else if file.kind == .video {
            source = nil
            delays = []
            let generator = AVAssetImageGenerator(asset: AVURLAsset(url: file.url))
            generator.appliesPreferredTrackTransform = true
            generator.requestedTimeToleranceBefore = .zero
            generator.requestedTimeToleranceAfter = .zero
            self.generator = generator
        } else {
            let source = CGImageSourceCreateWithURL(file.url as CFURL, nil)
            self.source = source
            delays = file.kind == .animatedImage ? source.map(Media.delays) ?? [] : []
            generator = nil
        }
    }

    var frameCount: Int { delays.count }
    func delay(_ index: Int) -> Double { delays.indices.contains(index) ? delays[index] : 0.1 }

    func frame(_ index: Int) -> CGImage? {
        if let cached, cached.index == index { return cached.image }
        guard let source, let image = Media.image(from: source, index: index) else { return nil }
        cached = (index, image)
        return image
    }

    /// `seconds` wraps around the clip length.
    func image(at seconds: Double) async -> CGImage? {
        switch file.kind {
        case .image: return frame(0)
        case .web: return await WebSnapshot.image(of: file)
        case .dynamicHEIC: return frame(Int(seconds))
        case .animatedImage:
            let total = delays.reduce(0, +)
            guard total > 0 else { return frame(0) }
            var rest = seconds.truncatingRemainder(dividingBy: total)
            for (index, delay) in delays.enumerated() {
                if rest < delay { return frame(index) }
                rest -= delay
            }
            return frame(delays.count - 1)
        case .video:
            if length == nil { length = await Media.length(of: file) }
            guard let generator, let length, length > 0 else { return nil }
            // The exact end has no frame to return.
            let time = min(seconds.truncatingRemainder(dividingBy: length), max(0, length - 0.05))
            return try? await generator.image(at: CMTime(seconds: time, preferredTimescale: 6000)).image
        }
    }

    func scheduledImage(_ coordinate: Coordinate) -> CGImage? {
        guard let source else { return nil }
        return frame(Media.scheduledIndex(of: source, coordinate: coordinate))
    }
}

/// Draws a complete wallpaper (single file or collage) at one moment, for any canvas size.
final class FrameRenderer: @unchecked Sendable { // Immutable; each source is an actor.
    private let wallpaper: Wallpaper
    private let coordinate: Coordinate
    private let sources: [MediaFile: FrameSource]

    init(_ wallpaper: Wallpaper, coordinate: Coordinate) {
        self.wallpaper = wallpaper
        self.coordinate = coordinate
        sources = Dictionary(uniqueKeysWithValues: Set(wallpaper.source.files).map { ($0, FrameSource($0)) })
    }

    /// Longest clip in seconds; 0 when nothing moves.
    func duration() async -> Double {
        var longest = 0.0
        for file in sources.keys where file.kind.isAnimated { longest = max(longest, await Media.length(of: file)) }
        return longest
    }

    /// - Parameter pickHEICIndex: read `seconds` as an image index, as the frame picker does.
    func draw(in context: CGContext, size: CGSize, at seconds: Double, pickHEICIndex: Bool) async {
        var background = RGB.black
        var cells: [CollageCell] = []
        switch wallpaper.source {
        case .media(let file): cells = [CollageCell(media: file, frame: .full, scaling: wallpaper.scaling)]
        case .collage(let collage):
            cells = collage.cells
            background = collage.background
        }
        var images: [(CollageCell, CGImage)] = []
        for cell in cells {
            guard let source = sources[cell.media] else { continue }
            let useSchedule = cell.media.kind == .dynamicHEIC && !pickHEICIndex
            let image = useSchedule ? await source.scheduledImage(coordinate) : await source.image(at: seconds)
            if let image { images.append((cell, image)) }
        }

        context.setFillColor(red: background.red, green: background.green, blue: background.blue, alpha: 1)
        context.fill(CGRect(origin: .zero, size: size))
        context.interpolationQuality = .high
        for (cell, image) in images {
            let rect = Geometry.rect(cell.frame, in: size)
            context.saveGState()
            // Core Graphics is y-up: flip the centre, and rotate the other way for clockwise.
            context.translateBy(x: rect.midX, y: size.height - rect.midY)
            context.rotate(by: CGFloat(-cell.rotation * Double.pi / 180))
            context.translateBy(x: -rect.width / 2, y: -rect.height / 2)
            let bounds = CGRect(origin: .zero, size: rect.size)
            let radius = min(rect.width, rect.height) * CGFloat(min(max(cell.cornerRadius, 0), 0.5))
            context.addPath(CGPath(roundedRect: bounds, cornerWidth: radius, cornerHeight: radius, transform: nil))
            context.clip()
            context.draw(image, in: Geometry.contentRect(content: CGSize(width: image.width, height: image.height),
                                                       container: rect.size, scaling: cell.scaling))
            context.restoreGState()
        }
    }

    func image(size: CGSize, at seconds: Double, pickHEICIndex: Bool) async -> CGImage? {
        guard size.width >= 1, size.height >= 1,
              let context = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        await draw(in: context, size: size, at: seconds, pickHEICIndex: pickHEICIndex)
        return context.makeImage()
    }
}
