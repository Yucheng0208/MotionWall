import Foundation

public enum MediaKind: String, Codable, Sendable {
    case video
    /// Animated GIF or APNG.
    case animatedImage
    /// Multi-image HEIC carrying Apple's solar / time / appearance metadata.
    case dynamicHEIC
    case image
    /// A live web page; `MediaFile.address` says which.
    case web

    public var isAnimated: Bool { self == .video || self == .animatedImage }
}

/// A file copied into the app's media folder.
public struct MediaFile: Codable, Hashable, Sendable {
    public var kind: MediaKind
    public var fileName: String
    /// Web pages only: an http(s) address, or a file URL left in place because pages load
    /// their scripts and images from the same folder.
    public var address: URL?
    /// Web pages only: what the page sees as `prefers-color-scheme`.
    public var pageAppearance: AppearanceMode?

    public init(kind: MediaKind, fileName: String) {
        self.kind = kind
        self.fileName = fileName
    }

    public static func web(_ address: URL) -> MediaFile {
        var file = MediaFile(kind: .web, fileName: "")
        file.address = address
        return file
    }
}

public enum Scaling: String, Codable, CaseIterable, Sendable {
    case fill, fit, stretch, center
}

/// Rectangle in 0...1 canvas units with a top-left origin.
public struct UnitRect: Codable, Hashable, Sendable {
    public var x, y, width, height: Double
    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }
    public static let full = UnitRect(x: 0, y: 0, width: 1, height: 1)
}

public struct RGB: Codable, Hashable, Sendable {
    public var red, green, blue: Double
    public init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }
    public static let black = RGB(red: 0, green: 0, blue: 0)
}

public struct CollageCell: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var media: MediaFile
    public var frame: UnitRect
    /// Clockwise degrees.
    public var rotation: Double
    /// Fraction of the cell's shorter side, 0...0.5.
    public var cornerRadius: Double
    public var scaling: Scaling

    public init(id: UUID = UUID(), media: MediaFile, frame: UnitRect, rotation: Double = 0,
                cornerRadius: Double = 0, scaling: Scaling = .fill) {
        self.id = id
        self.media = media
        self.frame = frame
        self.rotation = rotation
        self.cornerRadius = cornerRadius
        self.scaling = scaling
    }
}

/// Cells are ordered back to front.
public struct Collage: Codable, Hashable, Sendable {
    public var cells: [CollageCell]
    public var background: RGB
    public init(cells: [CollageCell] = [], background: RGB = .black) {
        self.cells = cells
        self.background = background
    }
}

public enum WallpaperSource: Codable, Hashable, Sendable {
    case media(MediaFile)
    case collage(Collage)

    public var files: [MediaFile] {
        switch self {
        case .media(let file): return [file]
        case .collage(let collage): return collage.cells.map(\.media)
        }
    }
}

/// What stays on screen while power saving is active.
public enum PowerStill: Codable, Hashable, Sendable {
    case currentFrame
    /// Seconds into the clip; image index for a dynamic HEIC.
    case frame(Double)
    case photo(MediaFile)
}

public struct Wallpaper: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var name: String
    public var source: WallpaperSource
    public var scaling: Scaling
    public var powerStill: PowerStill

    public init(id: UUID = UUID(), name: String, source: WallpaperSource,
                scaling: Scaling = .fill, powerStill: PowerStill = .currentFrame) {
        self.id = id
        self.name = name
        self.source = source
        self.scaling = scaling
        self.powerStill = powerStill
    }

    public var files: [MediaFile] {
        if case .photo(let photo) = powerStill { return source.files + [photo] }
        return source.files
    }
}

public enum LockScreenMode: String, Codable, CaseIterable, Sendable {
    /// MotionWall leaves the system wallpaper alone.
    case off
    case still
    /// Animated; needs macOS 26 or later.
    case video
}

public enum AppearanceMode: String, Codable, CaseIterable, Sendable {
    case system, light, dark
}

public struct AppState: Codable, Equatable, Sendable {
    public var wallpapers: [Wallpaper] = []
    /// Used by every display without its own entry in `perDisplay`.
    public var defaultWallpaper: UUID?
    public var perDisplay: [String: UUID] = [:]
    public var power = PowerSettings()
    public var lockMode: LockScreenMode = .off
    public var lockWallpaper: UUID?
    public var lockFrame: Double = 0
    public var appearance: AppearanceMode = .system
    public var language: AppLanguage = .system
    /// Coordinates for solar HEICs; nil means "estimate from the time zone".
    public var latitude: Double?
    public var longitude: Double?

    public init() {}

    public func wallpaper(_ id: UUID?) -> Wallpaper? {
        guard let id else { return nil }
        return wallpapers.first { $0.id == id }
    }

    public func wallpaper(forDisplay display: String) -> Wallpaper? {
        wallpaper(perDisplay[display]) ?? wallpaper(defaultWallpaper)
    }

    public var referencedFiles: Set<String> {
        Set(wallpapers.flatMap(\.files).map(\.fileName)).subtracting([""])
    }

    public mutating func remove(_ id: UUID) {
        wallpapers.removeAll { $0.id == id }
        if defaultWallpaper == id { defaultWallpaper = nil }
        perDisplay = perDisplay.filter { $0.value != id }
        if lockWallpaper == id { lockWallpaper = nil }
    }
}
