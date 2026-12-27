import CoreGraphics
import MotionWallCore

/// Wallpapers drawn by the app itself. Every motion completes whole cycles within `loop`,
/// so the last frame leads back into the first.
enum Starter: String, CaseIterable, Identifiable, LoopSource {
    case aurora, ocean, night, pastel

    static let loop = 12.0
    var id: String { rawValue }

    var title: L10n {
        switch self {
        case .aurora: return .aurora
        case .ocean: return .ocean
        case .night: return .night
        case .pastel: return .pastel
        }
    }

    func duration() async -> Double { Self.loop }

    func draw(in context: CGContext, size: CGSize, at seconds: Double, pickHEICIndex: Bool) async {
        draw(in: context, size: size, at: seconds)
    }

    func image(size: CGSize, at seconds: Double) -> CGImage? {
        guard let context = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        draw(in: context, size: size, at: seconds)
        return context.makeImage()
    }

    /// Core Graphics coordinates: y points up.
    func draw(in c: CGContext, size: CGSize, at seconds: Double) {
        let turn = seconds / Self.loop * 2 * Double.pi
        c.saveGState()
        defer { c.restoreGState() }
        switch self {
        case .aurora:
            Self.vertical(c, size, [(0, 0x05060F), (1, 0x0B1533)])
            Self.blobs(c, size, turn, alpha: 0.75, colors: [0x19E3B1, 0x2B6BFF, 0x8A3DFF, 0x12B5E5, 0xE14BC4])
        case .pastel:
            Self.vertical(c, size, [(0, 0xFFD9E8), (1, 0xDCE9FF)])
            Self.blobs(c, size, turn, alpha: 0.9, colors: [0xFFB38A, 0xFF8FC2, 0xB79BFF, 0x8FD3FF, 0xFFE08F])
        case .ocean: Self.ocean(c, size, turn)
        case .night: Self.night(c, size, turn, seconds / Self.loop)
        }
    }

    private static func ocean(_ c: CGContext, _ size: CGSize, _ turn: Double) {
        let w = Double(size.width), h = Double(size.height)
        vertical(c, size, [(0.3, 0xFFB36B), (0.62, 0xFF6F91), (1, 0x3B2A78)])
        let sun = CGPoint(x: w * 0.5, y: h * (0.5 + 0.012 * sin(turn)))
        glow(c, sun, h * 0.5, 0xFFE7A8, 0.75)
        c.setFillColor(color(0xFFF1C9))
        let r = h * 0.075
        c.fillEllipse(in: CGRect(x: Double(sun.x) - r, y: Double(sun.y) - r, width: r * 2, height: r * 2))
        let layers: [(level: Double, height: Double, waves: Double, speed: Double, color: UInt32)] = [
            (0.46, 0.012, 3, 1, 0xC2557F), (0.39, 0.018, 2, -1, 0x8A3F86), (0.30, 0.024, 2, 1, 0x553283),
            (0.20, 0.028, 1, -1, 0x34246B), (0.10, 0.030, 1, 1, 0x1B1649),
        ]
        for (index, layer) in layers.enumerated() {
            let path = CGMutablePath()
            path.move(to: .zero)
            for step in 0...120 {
                let x = Double(step) / 120
                let phase = x * layer.waves * 2 * Double.pi + Double(index) * 1.7
                let y = layer.level + layer.height * (sin(phase + layer.speed * turn) + 0.4 * sin(2 * phase - layer.speed * turn))
                path.addLine(to: CGPoint(x: x * w, y: y * h))
            }
            path.addLine(to: CGPoint(x: w, y: 0))
            path.closeSubpath()
            c.addPath(path)
            c.setFillColor(color(layer.color))
            c.fillPath()
        }
    }

    private static func night(_ c: CGContext, _ size: CGSize, _ turn: Double, _ progress: Double) {
        let w = Double(size.width), h = Double(size.height)
        vertical(c, size, [(0, 0x2A2F6B), (0.45, 0x141A45), (1, 0x060818)])
        glow(c, CGPoint(x: w * 0.35, y: h * 0.62), h * 0.7, 0x5B49C9, 0.30 + 0.06 * sin(turn))
        var random = Seeded(seed: 7)
        for _ in 0..<220 {
            let x = random.next() * w, y = (0.22 + 0.78 * random.next()) * h
            let radius = (0.0006 + 0.0016 * random.next() * random.next()) * h
            let cycles = 1 + Double(Int(random.next() * 3)), offset = random.next() * 2 * Double.pi
            c.setFillColor(color(0xFFFFFF, 0.55 + 0.4 * sin(turn * cycles + offset)))
            c.fillEllipse(in: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
        }
        // One shooting star per loop.
        let flight = (progress - 0.35) / 0.07
        if flight > 0, flight < 1 {
            let head = CGPoint(x: w * (0.78 - 0.34 * flight), y: h * (0.92 - 0.22 * flight))
            c.setLineCap(.round)
            for part in 0..<14 {
                let k = Double(part) / 14, tail = 0.012 * h
                c.setStrokeColor(color(0xFFFFFF, (1 - k) * sin(flight * Double.pi)))
                c.setLineWidth(0.003 * h * (1 - k * 0.7))
                c.move(to: CGPoint(x: Double(head.x) + k * 14 * tail, y: Double(head.y) + k * 14 * tail * 0.4))
                c.addLine(to: CGPoint(x: Double(head.x) + (k * 14 + 1) * tail, y: Double(head.y) + (k * 14 + 1) * tail * 0.4))
                c.strokePath()
            }
        }
        let moon = CGPoint(x: w * 0.76, y: h * 0.76), r = h * 0.055
        glow(c, moon, h * 0.26, 0xDDE4FF, 0.45)
        c.setFillColor(color(0xF4F2FF))
        c.fillEllipse(in: CGRect(x: Double(moon.x) - r, y: Double(moon.y) - r, width: r * 2, height: r * 2))
        for (base, height, hue, seed) in [(0.24, 0.16, UInt32(0x20285E), 3.0), (0.14, 0.14, 0x151B44, 11.0), (0.05, 0.11, 0x0A0D24, 23.0)] {
            let path = CGMutablePath()
            path.move(to: .zero)
            for step in 0...160 {
                let x = Double(step) / 160
                let ridge = 0.5 * abs(sin(x * 5.3 + seed)) + 0.3 * abs(sin(x * 11.9 + seed * 2)) + 0.2 * abs(sin(x * 27.1 + seed))
                path.addLine(to: CGPoint(x: x * w, y: (base + height * ridge) * h))
            }
            path.addLine(to: CGPoint(x: w, y: 0))
            path.closeSubpath()
            c.addPath(path)
            c.setFillColor(color(hue))
            c.fillPath()
        }
    }

    // MARK: Drawing helpers

    /// Large soft lights drifting on closed curves.
    private static func blobs(_ c: CGContext, _ size: CGSize, _ turn: Double, alpha: Double, colors: [UInt32]) {
        let w = Double(size.width), h = Double(size.height)
        for (index, hue) in colors.enumerated() {
            let i = Double(index), offset = i * 1.9
            let x = 0.5 + 0.36 * sin(turn + offset) * cos(i * 0.8) + 0.18 * cos(offset * 2)
            let y = 0.5 + 0.30 * cos(turn * (index % 2 == 0 ? 1 : -1) + offset) + 0.14 * sin(offset * 3)
            glow(c, CGPoint(x: x * w, y: y * h), max(w, h) * (0.42 + 0.05 * sin(turn + i)), hue, alpha)
        }
    }

    private static func glow(_ c: CGContext, _ center: CGPoint, _ radius: Double, _ hue: UInt32, _ alpha: Double) {
        // Eased stops: a plain two-stop gradient shows a visible edge.
        let stops: [(Double, Double)] = [(0, 1), (0.25, 0.74), (0.5, 0.36), (0.75, 0.09), (1, 0)]
        guard let gradient = gradient(stops.map { ($0.0, color(hue, alpha * $0.1)) }) else { return }
        c.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: CGFloat(radius), options: [])
    }

    /// Stops run from the bottom (0) to the top (1).
    private static func vertical(_ c: CGContext, _ size: CGSize, _ stops: [(Double, UInt32)]) {
        guard let gradient = gradient(stops.map { ($0.0, color($0.1)) }) else { return }
        c.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size.height),
                             options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }

    private static func gradient(_ stops: [(Double, CGColor)]) -> CGGradient? {
        CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: stops.map(\.1) as CFArray,
                   locations: stops.map { CGFloat($0.0) })
    }

    private static func color(_ hex: UInt32, _ alpha: Double = 1) -> CGColor {
        CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255,
                blue: CGFloat(hex & 255) / 255, alpha: CGFloat(min(max(alpha, 0), 1)))
    }

    /// The same stars in every frame.
    private struct Seeded {
        var seed: UInt64
        mutating func next() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double(seed >> 33) / Double(1 << 31)
        }
    }
}
