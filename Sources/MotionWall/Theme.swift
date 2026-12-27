import AppKit
import MotionWallCore
import SwiftUI

enum Brand {
    /// Lighter in Dark Mode, where it is also used for text.
    static let violet = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(srgbRed: 0.60, green: 0.45, blue: 1.0, alpha: 1)
            : NSColor(srgbRed: 0.45, green: 0.27, blue: 0.93, alpha: 1)
    })
    static let pink = Color(red: 1.0, green: 0.42, blue: 0.66)
    static let cyan = Color(red: 0.22, green: 0.74, blue: 0.96)
    static let gradient = LinearGradient(colors: [violet, pink], startPoint: .topLeading, endPoint: .bottomTrailing)
}

struct Logo: View {
    var size: CGFloat
    var body: some View {
        Image(nsImage: NSApplication.shared.applicationIconImage).resizable().frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// A white symbol on a coloured tile, as in System Settings.
struct SymbolTile: View {
    let symbol: String
    let color: Color
    var size: CGFloat = 24
    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
            .fill(color.gradient)
            .frame(width: size, height: size)
            .overlay(Image(systemName: symbol).font(.system(size: size * 0.5, weight: .semibold)).foregroundStyle(.white))
            .accessibilityHidden(true)
    }
}

enum Category: CaseIterable {
    case video, gif, heic, photo, web, collage

    var title: L10n {
        switch self {
        case .video: return .kindVideo
        case .gif: return .kindGIF
        case .heic: return .kindHEIC
        case .photo: return .kindPhoto
        case .web: return .kindWeb
        case .collage: return .collage
        }
    }
    var symbol: String {
        switch self {
        case .video: return "film"
        case .gif: return "square.stack.3d.forward.dottedline"
        case .heic: return "sun.horizon"
        case .photo: return "photo"
        case .web: return "globe"
        case .collage: return "rectangle.3.group"
        }
    }
}

extension Wallpaper {
    var category: Category {
        switch source {
        case .collage: return .collage
        case .media(let file):
            switch file.kind {
            case .video: return .video
            case .animatedImage: return .gif
            case .dynamicHEIC: return .heic
            case .image: return .photo
            case .web: return .web
            }
        }
    }
}

struct KindBadge: View {
    @EnvironmentObject private var model: AppModel
    let wallpaper: Wallpaper
    var body: some View {
        Label(model.t(wallpaper.category.title), systemImage: wallpaper.category.symbol)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(.black.opacity(0.45), in: Capsule())
    }
}

extension View {
    /// The raised surface used for cards throughout the app.
    func card(cornerRadius: CGFloat = 16, highlighted: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return background(Color(nsColor: .controlBackgroundColor), in: shape)
            .overlay {
                if highlighted {
                    shape.strokeBorder(Brand.gradient, lineWidth: 2.5)
                } else {
                    shape.strokeBorder(.primary.opacity(0.08))
                }
            }
    }

    func hoverLift(_ hovering: Bool) -> some View {
        scaleEffect(hovering ? 1.015 : 1)
            .shadow(color: .black.opacity(hovering ? 0.25 : 0.10), radius: hovering ? 14 : 5, y: hovering ? 7 : 2)
            .animation(.easeOut(duration: 0.18), value: hovering)
    }
}

/// A built-in wallpaper in motion, drawn directly.
struct StarterPreview: View {
    let starter: Starter
    var isPlaying: Bool
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 24, paused: !isPlaying)) { timeline in
            Canvas { context, size in
                let seconds = isPlaying ? timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: Starter.loop) : 0
                context.withCGContext { c in
                    c.translateBy(x: 0, y: size.height)
                    c.scaleBy(x: 1, y: -1)
                    starter.draw(in: c, size: size, at: seconds)
                }
            }
        }
        .accessibilityHidden(true)
    }
}
