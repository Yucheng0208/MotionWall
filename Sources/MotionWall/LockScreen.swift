import AppKit
import AVFoundation
import MotionWallCore
import VideoToolbox

enum LockScreenError: Error {
    case unsupportedMacOS
    case exportFailed
}

/// The Lock Screen shows the system wallpaper, so both modes work by changing that.
@MainActor
final class LockScreenController {
    private let system = SystemWallpaper(
        root: FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/com.apple.wallpaper"),
        backups: AppFolders.backups,
        template: AerialOverride.isNeeded ? AerialOverride.appleCatalogue : nil)
    private let defaults = UserDefaults.standard
    private let originalsKey = "originalDesktopPictures"
    private let videoKey = "lockVideoID"
    private let stillsKey = "lockStills"

    static var supportsVideo: Bool {
        ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 26
    }

    var isInUse: Bool { defaults.object(forKey: stillsKey) != nil || defaults.object(forKey: videoKey) != nil }

    // MARK: Still

    func applyStill(_ wallpaper: Wallpaper, at seconds: Double, coordinate: Coordinate) async throws {
        try await removeVideo()
        try AppFolders.create()
        rememberOriginals()
        let renderer = FrameRenderer(wallpaper, coordinate: coordinate)
        var stills: [String: String] = [:]
        for screen in NSScreen.screens {
            guard let image = await renderer.image(size: screen.pixelSize, at: seconds, pickHEICIndex: wallpaper.isSingleHEIC),
                  let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
                throw LockScreenError.exportFailed
            }
            // A new name each time: macOS ignores a changed file at the same path.
            let url = AppFolders.lockScreen.appendingPathComponent(UUID().uuidString + ".png")
            try data.write(to: url)
            stills[screen.stableID] = url.path
        }
        defaults.set(stills, forKey: stillsKey)
        try setStills()
        let current = Set(stills.values)
        for old in (try? FileManager.default.contentsOfDirectory(at: AppFolders.lockScreen, includingPropertiesForKeys: nil)) ?? []
        where !current.contains(old.path) {
            try? FileManager.default.removeItem(at: old)
        }
    }

    /// The public API changes only the Space being shown, so this also runs on Space changes.
    func reapplyStill() { try? setStills() }

    private func setStills() throws {
        guard let stills = defaults.dictionary(forKey: stillsKey) as? [String: String] else { return }
        for screen in NSScreen.screens {
            guard let path = stills[screen.stableID], FileManager.default.fileExists(atPath: path) else { continue }
            let url = URL(fileURLWithPath: path)
            guard NSWorkspace.shared.desktopImageURL(for: screen) != url else { continue }
            try NSWorkspace.shared.setDesktopImageURL(url, for: screen, options: [:])
        }
    }

    private func rememberOriginals() {
        var originals = defaults.dictionary(forKey: originalsKey) as? [String: String] ?? [:]
        for screen in NSScreen.screens where originals[screen.stableID] == nil {
            guard let url = NSWorkspace.shared.desktopImageURL(for: screen),
                  !url.path.hasPrefix(AppFolders.support.path) else { continue }
            originals[screen.stableID] = url.path
        }
        defaults.set(originals, forKey: originalsKey)
    }

    // MARK: Video

    func applyVideo(_ wallpaper: Wallpaper, coordinate: Coordinate, progress: @escaping @MainActor (Double) -> Void) async throws {
        guard Self.supportsVideo else { throw LockScreenError.unsupportedMacOS }
        try system.check() // Fail before minutes of encoding, not after.

        let size = Geometry.encodeSize(NSScreen.main?.pixelSize ?? CGSize(width: 3840, height: 2160))
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("MotionWall-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }

        let renderer = FrameRenderer(wallpaper, coordinate: coordinate)
        let movie = try await VideoExporter.export(renderer, size: size, folder: folder, progress: progress)
        guard let preview = await renderer.image(size: Geometry.encodeSize(size, longestSide: 960), at: 0, pickHEICIndex: false),
              let png = NSBitmapImageRep(cgImage: preview).representation(using: .png, properties: [:]) else {
            throw LockScreenError.exportFailed
        }

        let id = UUID().uuidString
        let video = system.video(id), thumbnail = system.thumbnail(id)
        do {
            for url in [video, thumbnail] {
                try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            }
            try FileManager.default.moveItem(at: movie, to: video)
            try png.write(to: thumbnail)
            try system.install(id: id, title: wallpaper.name)
            if AerialOverride.isNeeded { AerialOverride.install(system.manifest) }
        } catch {
            try? FileManager.default.removeItem(at: video)
            try? FileManager.default.removeItem(at: thumbnail)
            throw error
        }
        defaults.removeObject(forKey: stillsKey)
        defaults.set(id, forKey: videoKey)
        await restartWallpaperAgent()
        // The agent may write its old state back while it exits.
        guard system.isInstalled(id: id) else { throw SystemWallpaperError.changedDuringEdit }
    }

    private func removeVideo() async throws {
        guard defaults.string(forKey: videoKey) != nil else { return }
        if AerialOverride.isNeeded { AerialOverride.remove() }
        try system.uninstall()
        defaults.removeObject(forKey: videoKey)
        await restartWallpaperAgent()
    }

    private func restartWallpaperAgent() async {
        // launchd starts it again at once; it has no public "reload".
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/killall")
        process.arguments = ["WallpaperAgent", "WallpaperAerialsExtension"]
        process.standardError = FileHandle.nullDevice
        try? process.run()
        try? await Task.sleep(for: .seconds(2))
    }

    /// At launch: macOS refreshes its catalogue now and then, which drops our video.
    func repairVideo(title: String) async {
        guard Self.supportsVideo, let id = defaults.string(forKey: videoKey),
              (try? system.repair(id: id, title: title)) == true else { return }
        // Needed when the video was applied before an update to macOS 27.
        if AerialOverride.isNeeded { AerialOverride.install(system.manifest) }
        await restartWallpaperAgent()
    }

    // MARK: Restore

    func restore() async throws {
        try await removeVideo()
        defaults.removeObject(forKey: stillsKey)
        let originals = defaults.dictionary(forKey: originalsKey) as? [String: String] ?? [:]
        for screen in NSScreen.screens {
            guard let path = originals[screen.stableID], FileManager.default.fileExists(atPath: path) else { continue }
            try NSWorkspace.shared.setDesktopImageURL(URL(fileURLWithPath: path), for: screen, options: [:])
        }
        defaults.removeObject(forKey: originalsKey)
    }
}

extension Wallpaper {
    var isSingleHEIC: Bool {
        if case .media(let file) = source { return file.kind == .dynamicHEIC }
        return false
    }
}

/// macOS 27 no longer reads the per-user aerial catalogue. Two settings of its aerial extension
/// make it load one from a path instead. Undocumented, like the catalogue itself.
enum AerialOverride {
    static let isNeeded = ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27
    static let appleCatalogue = URL(fileURLWithPath:
        "/System/Library/ExtensionKit/Extensions/WallpaperAerialsExtension.appex/Contents/Resources/entries.json")

    private static let domain = "com.apple.wallpaper.aerial" as CFString
    private static let keys = ["AerialManifestLocalPathOverride", "AerialManifestForceLocal"]
    private static let savedKey = "previousAerialOverride"

    static func install(_ catalogue: URL) {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: savedKey) == nil {
            var previous: [String: Any] = [:]
            for key in keys { previous[key] = CFPreferencesCopyAppValue(key as CFString, domain) }
            defaults.set(previous, forKey: savedKey)
        }
        set([keys[0]: catalogue.path, keys[1]: true])
    }

    static func remove() {
        guard let previous = UserDefaults.standard.dictionary(forKey: savedKey) else { return }
        set(previous)
        UserDefaults.standard.removeObject(forKey: savedKey)
    }

    private static func set(_ values: [String: Any]) {
        for key in keys { CFPreferencesSetAppValue(key as CFString, values[key] as CFPropertyList?, domain) }
        CFPreferencesAppSynchronize(domain)
    }
}

/// Something that can be drawn at any moment of a loop.
protocol LoopSource: Sendable {
    /// Seconds; 0 when nothing moves.
    func duration() async -> Double
    func draw(in context: CGContext, size: CGSize, at seconds: Double, pickHEICIndex: Bool) async
}

extension FrameRenderer: LoopSource {}

/// Renders any wallpaper to a looping HEVC movie.
enum VideoExporter {
    static let fps = 30
    static let longestClip = 60.0
    /// Third-party tools report that short clips do not loop well as system aerials.
    static let minimumLength = 80.0

    static func export(_ renderer: any LoopSource, size: CGSize, folder: URL, lengthened: Bool = true,
                       progress: @escaping @MainActor (Double) -> Void) async throws -> URL {
        let duration = await renderer.duration()
        let seconds = duration > 0 ? min(duration, longestClip) : 5
        let frameCount = max(fps, Int((seconds * Double(fps)).rounded()))
        let clip = folder.appendingPathComponent("clip.mov")

        let writer = try AVAssetWriter(outputURL: clip, fileType: .mov)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.hevc,
            AVVideoWidthKey: Int(size.width),
            AVVideoHeightKey: Int(size.height),
            AVVideoColorPropertiesKey: [
                AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
                AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
                AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2,
            ],
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: Int(size.width * size.height * CGFloat(fps) * 0.08),
                AVVideoExpectedSourceFrameRateKey: fps,
                AVVideoMaxKeyFrameIntervalKey: fps,
                // Match Apple's own aerials: 10-bit, closed GOPs, and a half-rate base layer that
                // the system uses to slow playback down when locking and unlocking.
                AVVideoProfileLevelKey: kVTProfileLevel_HEVC_Main10_AutoLevel as String,
                kVTCompressionPropertyKey_AllowOpenGOP as String: false,
                kVTCompressionPropertyKey_BaseLayerFrameRate as String: Double(fps) / 2,
            ],
        ])
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: Int(size.width),
            kCVPixelBufferHeightKey as String: Int(size.height),
        ])
        guard writer.canAdd(input) else { throw LockScreenError.exportFailed }
        writer.add(input)
        guard writer.startWriting() else { throw writer.error ?? LockScreenError.exportFailed }
        writer.startSession(atSourceTime: .zero)

        do {
            for index in 0..<frameCount {
                while !input.isReadyForMoreMediaData {
                    guard writer.status == .writing else { throw writer.error ?? LockScreenError.exportFailed }
                    try await Task.sleep(for: .milliseconds(5))
                }
                try Task.checkCancellation()
                var buffer: CVPixelBuffer?
                guard let pool = adaptor.pixelBufferPool,
                      CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer) == kCVReturnSuccess, let buffer else {
                    throw LockScreenError.exportFailed
                }
                try await fill(buffer, size: size, renderer: renderer, seconds: Double(index) / Double(fps))
                guard adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(index), timescale: CMTimeScale(fps))) else {
                    throw writer.error ?? LockScreenError.exportFailed
                }
                if index % 10 == 0 { await progress(Double(index) / Double(frameCount)) }
            }
        } catch {
            writer.cancelWriting()
            throw error
        }
        input.markAsFinished()
        writer.endSession(atSourceTime: CMTime(value: CMTimeValue(frameCount), timescale: CMTimeScale(fps)))
        await writer.finishWriting()
        guard writer.status == .completed else { throw writer.error ?? LockScreenError.exportFailed }
        return lengthened ? try await lengthen(clip, folder: folder) : clip
    }

    private static func fill(_ buffer: CVPixelBuffer, size: CGSize, renderer: any LoopSource, seconds: Double) async throws {
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        guard let context = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer), width: Int(size.width), height: Int(size.height),
            bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { throw LockScreenError.exportFailed }
        await renderer.draw(in: context, size: size, at: seconds, pickHEICIndex: false)
    }

    /// Repeats the encoded clip without encoding it again.
    private static func lengthen(_ clip: URL, folder: URL) async throws -> URL {
        let asset = AVURLAsset(url: clip)
        let duration = try await asset.load(.duration)
        guard duration.seconds > 0, duration.seconds < minimumLength else { return clip }
        let composition = AVMutableComposition()
        guard let source = try await asset.loadTracks(withMediaType: .video).first,
              let track = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid),
              let session = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetPassthrough) else {
            throw LockScreenError.exportFailed
        }
        for _ in 0..<Int((minimumLength / duration.seconds).rounded(.up)) {
            try track.insertTimeRange(CMTimeRange(start: .zero, duration: duration), of: source, at: composition.duration)
        }
        let output = folder.appendingPathComponent("loop.mov")
        session.outputURL = output
        session.outputFileType = .mov
        await session.export()
        guard session.status == .completed else { throw session.error ?? LockScreenError.exportFailed }
        return output
    }
}
