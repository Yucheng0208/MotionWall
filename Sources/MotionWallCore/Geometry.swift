#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

public enum Geometry {
    /// Where `content` goes inside a container of size `container`.
    public static func contentRect(content: CGSize, container: CGSize, scaling: Scaling) -> CGRect {
        guard content.width > 0, content.height > 0, container.width > 0, container.height > 0 else {
            return CGRect(origin: .zero, size: container)
        }
        let sx = container.width / content.width
        let sy = container.height / content.height
        let size: CGSize
        switch scaling {
        case .stretch: size = container
        case .center: size = content
        case .fill:
            let s = max(sx, sy)
            size = CGSize(width: content.width * s, height: content.height * s)
        case .fit:
            let s = min(sx, sy)
            size = CGSize(width: content.width * s, height: content.height * s)
        }
        return CGRect(x: (container.width - size.width) / 2, y: (container.height - size.height) / 2,
                      width: size.width, height: size.height)
    }

    public static let minimumCellSide = 0.05

    /// Keeps a collage cell usable: a minimum size, never larger than the canvas, fully inside it.
    public static func clamp(_ r: UnitRect) -> UnitRect {
        let w = min(max(finite(r.width, 0.3), minimumCellSide), 1)
        let h = min(max(finite(r.height, 0.3), minimumCellSide), 1)
        return UnitRect(x: min(max(finite(r.x, 0), 0), 1 - w), y: min(max(finite(r.y, 0), 0), 1 - h),
                        width: w, height: h)
    }

    public static func rect(_ r: UnitRect, in size: CGSize) -> CGRect {
        CGRect(x: r.x * size.width, y: r.y * size.height, width: r.width * size.width, height: r.height * size.height)
    }

    /// Splits the canvas into rows with the given column counts.
    public static func grid(rows: [Int], gap: Double = 0) -> [UnitRect] {
        let rows = rows.filter { $0 > 0 }
        guard !rows.isEmpty else { return [] }
        let h = (1 - gap * Double(rows.count + 1)) / Double(rows.count)
        return rows.enumerated().flatMap { row, columns -> [UnitRect] in
            let w = (1 - gap * Double(columns + 1)) / Double(columns)
            return (0..<columns).map { column in
                UnitRect(x: gap + Double(column) * (w + gap), y: gap + Double(row) * (h + gap), width: w, height: h)
            }
        }
    }

    /// A balanced grid for `count` items; wide canvases get more columns, tall ones more rows.
    public static func autoRows(count: Int, aspect: Double) -> [Int] {
        guard count > 0 else { return [] }
        let ideal = (Double(count) / max(aspect, 0.1)).squareRoot().rounded()
        let rowCount = min(max(Int(ideal), 1), count)
        return (0..<rowCount).map { count / rowCount + ($0 < count % rowCount ? 1 : 0) }
    }

    /// Repairs a window frame so the window is fully visible and not below its minimum size,
    /// unless the screen itself is smaller than that minimum.
    public static func windowFrame(_ frame: CGRect, visible: CGRect, minimum: CGSize) -> CGRect {
        guard visible.width > 0, visible.height > 0 else { return frame }
        let w = min(max(finite(frame.width, minimum.width), minimum.width), visible.width)
        let h = min(max(finite(frame.height, minimum.height), minimum.height), visible.height)
        return CGRect(x: min(max(finite(frame.minX, visible.minX), visible.minX), visible.maxX - w),
                      y: min(max(finite(frame.minY, visible.minY), visible.minY), visible.maxY - h),
                      width: w, height: h)
    }

    /// Pixel size for encoders: aspect kept, longest side capped, both sides even.
    public static func encodeSize(_ size: CGSize, longestSide: CGFloat = 3840) -> CGSize {
        guard size.width > 0, size.height > 0 else { return CGSize(width: 1920, height: 1080) }
        let s = min(1, longestSide / max(size.width, size.height))
        func even(_ v: CGFloat) -> CGFloat { max(2, (v * s / 2).rounded() * 2) }
        return CGSize(width: even(size.width), height: even(size.height))
    }

    private static func finite<T: BinaryFloatingPoint>(_ value: T, _ fallback: T) -> T {
        value.isFinite ? value : fallback
    }
}
