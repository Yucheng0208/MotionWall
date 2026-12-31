import CoreGraphics
import MotionWallCore

/// Wallpapers drawn by the app itself. Every motion completes whole cycles within `loop`,
/// so the last frame leads back into the first.
enum Starter: String, CaseIterable, Identifiable, LoopSource {
    case aurora, ocean, night, pastel, galaxy, rain, snow, fireflies, sakura, neon

    static let loop = 12.0
    var id: String { rawValue }

    var title: L10n {
        switch self {
        case .aurora: return .aurora
        case .ocean: return .ocean
        case .night: return .night
        case .pastel: return .pastel
        case .galaxy: return .galaxy
        case .rain: return .rain
        case .snow: return .snow
        case .fireflies: return .fireflies
        case .sakura: return .sakura
        case .neon: return .neon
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
        case .galaxy: Self.galaxy(c, size, seconds / Self.loop)
        case .rain: Self.rain(c, size, turn, seconds / Self.loop)
        case .snow: Self.snow(c, size, turn, seconds / Self.loop)
        case .fireflies: Self.fireflies(c, size, turn)
        case .sakura: Self.sakura(c, size, turn, seconds / Self.loop)
        case .neon: Self.neon(c, size, turn, seconds / Self.loop)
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

    /// Four equal arms, so a quarter turn leads back to the start.
    private static func galaxy(_ c: CGContext, _ size: CGSize, _ progress: Double) {
        let w = Double(size.width), h = Double(size.height)
        vertical(c, size, [(0, 0x0B0620), (1, 0x05030F)])
        glow(c, CGPoint(x: w * 0.5, y: h * 0.5), h * 0.8, 0x5B2FB8, 0.55)
        let hues: [UInt32] = [0xFFFFFF, 0xBFD4FF, 0xFFC9E8, 0xFFE3B8]
        var random = Seeded(seed: 21)
        for _ in 0..<320 {
            let distance = pow(random.next(), 0.6)
            let spread = (random.next() - 0.5) * (1.2 - distance)
            let radius = (0.0008 + 0.0020 * random.next()) * h
            let alpha = (0.35 + 0.6 * random.next()) * (1 - 0.5 * distance)
            let fill = color(hues[Int(random.next() * 4)], alpha)
            for arm in 0..<4 {
                let angle = (Double(arm) - progress) * Double.pi / 2 - distance * 4.2 + spread
                let x = w * 0.5 + cos(angle) * distance * h * 0.85
                let y = h * 0.5 + sin(angle) * distance * h * 0.46
                circle(c, x, y, radius, fill)
            }
        }
        glow(c, CGPoint(x: w * 0.5, y: h * 0.5), h * 0.26, 0xFFD9B0, 0.85)
    }

    private static func rain(_ c: CGContext, _ size: CGSize, _ turn: Double, _ progress: Double) {
        let w = Double(size.width), h = Double(size.height)
        vertical(c, size, [(0, 0x1B2440), (0.5, 0x141B33), (1, 0x0A0E1E)])
        let hues: [UInt32] = [0xFFB45E, 0xFF6F91, 0x5ECBFF, 0xFFE3A3, 0x9D7BFF]
        var lights = Seeded(seed: 5)
        for _ in 0..<30 {
            let x = lights.next() * w, y = (0.04 + 0.42 * lights.next()) * h, radius = (0.05 + 0.09 * lights.next()) * h
            let hue = hues[Int(lights.next() * 5)]
            glow(c, CGPoint(x: x, y: y), radius, hue, 0.45 + 0.12 * sin(turn + lights.next() * 2 * Double.pi))
        }
        var random = Seeded(seed: 9)
        c.setLineCap(.round)
        c.setLineWidth(CGFloat(0.0016 * h))
        for _ in 0..<260 {
            let x = random.next() * 1.1 * w, start = random.next(), cycles = 8 + Double(Int(random.next() * 6))
            let length = (0.03 + 0.05 * random.next()) * h, alpha = 0.12 + 0.35 * random.next()
            let y = (1.05 - 1.15 * fraction(start + cycles * progress)) * h
            c.setStrokeColor(color(0xBFD9FF, alpha))
            c.move(to: CGPoint(x: x, y: y))
            c.addLine(to: CGPoint(x: x + length * 0.12, y: y + length))
            c.strokePath()
        }
    }

    private static func snow(_ c: CGContext, _ size: CGSize, _ turn: Double, _ progress: Double) {
        let w = Double(size.width), h = Double(size.height)
        vertical(c, size, [(0, 0xDCE8F7), (0.45, 0x8FA9D6), (1, 0x35487F)])
        glow(c, CGPoint(x: w * 0.22, y: h * 0.78), h * 0.3, 0xFFFFFF, 0.5)
        circle(c, w * 0.22, h * 0.78, h * 0.045, color(0xFDFBF2))
        func hill(_ x: Double, _ base: Double, _ seed: Double) -> Double { base + 0.05 * sin(x * 4.1 + seed) + 0.02 * sin(x * 9.7 + seed * 2) }
        ground(c, size, 0x8DA3CC) { hill($0, 0.32, 5) }
        ground(c, size, 0xB8C8E6) { hill($0, 0.21, 17) }
        var trees = Seeded(seed: 31)
        for _ in 0..<16 {
            let x = trees.next(), height = (0.09 + 0.08 * trees.next()) * h
            let bottom = (hill(x, 0.21, 17) - 0.02) * h
            for part in 0..<3 {
                let k = Double(part), y = bottom + height * 0.26 * k, half = height * (0.26 - 0.06 * k)
                c.move(to: CGPoint(x: x * w - half, y: y))
                c.addLine(to: CGPoint(x: x * w + half, y: y))
                c.addLine(to: CGPoint(x: x * w, y: y + height * 0.48))
                c.closePath()
            }
            c.setFillColor(color(0x2F4A6D))
            c.fillPath()
        }
        ground(c, size, 0xF1F5FC) { hill($0, 0.10, 29) }
        var random = Seeded(seed: 13)
        for _ in 0..<240 {
            let x = random.next(), start = random.next(), cycles = 1 + Double(Int(random.next() * 2))
            let phase = random.next() * 2 * Double.pi, radius = (0.0015 + 0.0035 * random.next()) * h, alpha = 0.5 + 0.5 * random.next()
            let y = 1.05 - 1.1 * fraction(start + cycles * progress)
            circle(c, (x + 0.015 * sin(turn * cycles + phase)) * w, y * h, radius, color(0xFFFFFF, alpha))
        }
    }

    private static func fireflies(_ c: CGContext, _ size: CGSize, _ turn: Double) {
        let w = Double(size.width), h = Double(size.height)
        vertical(c, size, [(0, 0x06140F), (0.5, 0x0D2B25), (1, 0x123A3A)])
        glow(c, CGPoint(x: w * 0.5, y: h * 0.7), h * 0.75, 0x3F8F6B, 0.45)
        var trunks = Seeded(seed: 3)
        c.setFillColor(color(0x081A14))
        for _ in 0..<11 {
            let x = trunks.next() * w, width = (0.015 + 0.035 * trunks.next()) * h
            c.fill(CGRect(x: x, y: 0, width: width, height: h))
        }
        ground(c, size, 0x0A2019) { 0.20 + 0.04 * sin($0 * 6.1 + 2) + 0.01 * sin($0 * 31) }
        ground(c, size, 0x050F0B) { 0.10 + 0.03 * sin($0 * 5.3 + 5) + 0.01 * sin($0 * 43) }
        var random = Seeded(seed: 17)
        for _ in 0..<46 {
            let x = random.next(), y = 0.1 + 0.6 * random.next()
            let reachX = 0.03 + 0.05 * random.next(), reachY = 0.03 + 0.06 * random.next()
            let laps = 1 + Double(Int(random.next() * 2)), phase = random.next() * 2 * Double.pi
            let blinks = 1 + Double(Int(random.next() * 3))
            let light = max(0, sin(turn * blinks + phase * 3))
            let at = CGPoint(x: (x + reachX * sin(turn * laps + phase)) * w, y: (y + reachY * cos(turn + phase)) * h)
            glow(c, at, h * 0.045, 0xD8FF7A, 0.8 * light)
            circle(c, Double(at.x), Double(at.y), h * 0.0032, color(0xF8FFD0, light))
        }
    }

    private static func sakura(_ c: CGContext, _ size: CGSize, _ turn: Double, _ progress: Double) {
        let w = Double(size.width), h = Double(size.height)
        vertical(c, size, [(0, 0xFFF3F6), (0.55, 0xFFD3E2), (1, 0xBFD8F5)])
        glow(c, CGPoint(x: w * 0.8, y: h * 0.8), h * 0.6, 0xFFFFFF, 0.7)
        ground(c, size, 0xF6B9CF) { 0.27 + 0.05 * sin($0 * 5.1 + 4) + 0.02 * sin($0 * 12.3) }
        ground(c, size, 0xEC96B8) { 0.17 + 0.04 * sin($0 * 4.3 + 9) + 0.02 * sin($0 * 10.1) }
        ground(c, size, 0xD5709D) { 0.07 + 0.03 * sin($0 * 5.7 + 19) + 0.01 * sin($0 * 14.9) }
        let hues: [UInt32] = [0xFFB7CF, 0xFF9BBD, 0xFFE9F0]
        var random = Seeded(seed: 23)
        for _ in 0..<130 {
            let x = random.next() * 1.3, start = random.next(), cycles = 1 + Double(Int(random.next() * 2))
            let radius = (0.007 + 0.011 * random.next()) * h, phase = random.next() * 2 * Double.pi
            let spins = 1 + Double(Int(random.next() * 2)), hue = hues[Int(random.next() * 3)]
            let fall = fraction(start + cycles * progress)
            let angle = phase + turn * spins
            c.saveGState()
            c.translateBy(x: CGFloat((x - 0.25 * fall + 0.02 * sin(turn + phase)) * w), y: CGFloat((1.06 - 1.12 * fall) * h))
            c.rotate(by: CGFloat(angle))
            let thickness = radius * (0.25 + 0.4 * abs(cos(angle)))
            c.setFillColor(color(hue, 0.92))
            c.fillEllipse(in: CGRect(x: -radius, y: -thickness, width: radius * 2, height: thickness * 2))
            c.restoreGState()
        }
    }

    private static func neon(_ c: CGContext, _ size: CGSize, _ turn: Double, _ progress: Double) {
        let w = Double(size.width), h = Double(size.height), horizon = h * 0.42
        vertical(c, size, [(0.42, 0xB02A8F), (0.62, 0x4A1580), (1, 0x0B0524)])
        var random = Seeded(seed: 41)
        for _ in 0..<110 {
            let x = random.next() * w, y = (0.6 + 0.4 * random.next()) * h, radius = (0.0007 + 0.0014 * random.next()) * h
            let cycles = 1 + Double(Int(random.next() * 3)), phase = random.next() * 2 * Double.pi
            circle(c, x, y, radius, color(0xFFFFFF, 0.5 + 0.4 * sin(turn * cycles + phase)))
        }
        glow(c, CGPoint(x: w * 0.5, y: h * 0.58), h * 0.5, 0xFF5FA8, 0.75 + 0.1 * sin(turn))
        circle(c, w * 0.5, h * 0.58, h * 0.2, color(0xFFD76B))
        c.setFillColor(color(0xC23A93))
        for bar in 0..<5 {
            let k = Double(bar)
            c.fill(CGRect(x: w * 0.5 - h * 0.21, y: horizon + (0.004 + 0.034 * k) * h, width: h * 0.42, height: (0.015 - 0.0024 * k) * h))
        }
        c.setFillColor(color(0x14062E))
        c.fill(CGRect(x: 0, y: 0, width: w, height: horizon))
        c.setLineWidth(CGFloat(0.0025 * h))
        c.setStrokeColor(color(0x38E8FF, 0.6))
        for line in -24...24 {
            let k = Double(line)
            c.move(to: CGPoint(x: w * 0.5 + k * 0.05 * h, y: horizon))
            c.addLine(to: CGPoint(x: w * 0.5 + k * 0.32 * h, y: 0))
        }
        c.strokePath()
        // Rows come closer; after a whole number of rows the picture is the same again.
        for row in 0..<24 {
            let depth = 1 + Double(row) - fraction(progress * 9)
            let y = horizon - horizon / depth
            c.setStrokeColor(color(0x38E8FF, min(0.9, 2.4 / depth)))
            c.move(to: CGPoint(x: 0, y: y))
            c.addLine(to: CGPoint(x: w, y: y))
            c.strokePath()
        }
        glow(c, CGPoint(x: w * 0.5, y: horizon), h * 0.35, 0xFF8AD0, 0.35)
    }

    // MARK: Drawing helpers

    private static func fraction(_ value: Double) -> Double { value - value.rounded(.down) }

    private static func circle(_ c: CGContext, _ x: Double, _ y: Double, _ radius: Double, _ fill: CGColor) {
        c.setFillColor(fill)
        c.fillEllipse(in: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
    }

    /// Fills everything below a line; `height` takes and returns fractions of the picture.
    private static func ground(_ c: CGContext, _ size: CGSize, _ hue: UInt32, _ height: (Double) -> Double) {
        let w = Double(size.width), h = Double(size.height)
        c.move(to: .zero)
        for step in 0...160 {
            let x = Double(step) / 160
            c.addLine(to: CGPoint(x: x * w, y: height(x) * h))
        }
        c.addLine(to: CGPoint(x: w, y: 0))
        c.closePath()
        c.setFillColor(color(hue))
        c.fillPath()
    }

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
