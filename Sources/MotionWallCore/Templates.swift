import Foundation

/// A place in a collage that waits for a file.
public struct TemplateSlot: Hashable, Identifiable, Sendable {
    public var id = UUID()
    public var frame: UnitRect
    public var rotation: Double
    public var cornerRadius: Double

    init(_ frame: UnitRect, rotation: Double = 0, cornerRadius: Double = 0) {
        self.frame = frame
        self.rotation = rotation
        self.cornerRadius = cornerRadius
    }

    public func cell(with media: MediaFile) -> CollageCell {
        CollageCell(id: id, media: media, frame: frame, rotation: rotation, cornerRadius: cornerRadius)
    }
}

public enum CollageTemplate: String, CaseIterable, Identifiable, Sendable {
    case split, trio, grid, wall, cinema, spotlight

    public var id: String { rawValue }

    public var title: L10n {
        switch self {
        case .split: return .templateSplit
        case .trio: return .templateTrio
        case .grid: return .templateGrid
        case .wall: return .templateWall
        case .cinema: return .templateCinema
        case .spotlight: return .templateSpotlight
        }
    }

    /// Ordered back to front, like collage cells. Every call makes new ids.
    public var slots: [TemplateSlot] {
        switch self {
        case .split: return Geometry.grid(rows: [2]).map { TemplateSlot($0) }
        case .trio:
            return [UnitRect(x: 0.02, y: 0.03, width: 0.60, height: 0.94), UnitRect(x: 0.64, y: 0.03, width: 0.34, height: 0.455),
                    UnitRect(x: 0.64, y: 0.515, width: 0.34, height: 0.455)].map { TemplateSlot($0, cornerRadius: 0.05) }
        case .grid: return Geometry.grid(rows: [2, 2], gap: 0.03).map { TemplateSlot($0, cornerRadius: 0.08) }
        case .wall:
            return [(0.05, 0.08, -7.0), (0.36, 0.05, 4), (0.66, 0.10, -3), (0.16, 0.50, 5), (0.52, 0.48, -6)].map {
                TemplateSlot(UnitRect(x: $0.0, y: $0.1, width: 0.29, height: 0.42), rotation: $0.2, cornerRadius: 0.04)
            }
        case .cinema:
            return [0.06, 0.36, 0.66].map { TemplateSlot(UnitRect(x: 0, y: $0, width: 1, height: 0.28)) }
        case .spotlight:
            return [TemplateSlot(.full), TemplateSlot(UnitRect(x: 0.66, y: 0.62, width: 0.30, height: 0.32), cornerRadius: 0.1)]
        }
    }

    public var background: RGB {
        switch self {
        case .wall: return RGB(red: 0.93, green: 0.89, blue: 0.83)
        case .trio, .grid: return RGB(red: 0.09, green: 0.08, blue: 0.15)
        case .split, .cinema, .spotlight: return .black
        }
    }

    /// Where a filled slot goes, so that filling slots in any order keeps the template's layers.
    public static func insertionIndex(of slot: UUID, order: [UUID], in cells: [CollageCell]) -> Int {
        guard let position = order.firstIndex(of: slot) else { return cells.count }
        let later = Set(order[(position + 1)...])
        return cells.firstIndex { later.contains($0.id) } ?? cells.count
    }
}
