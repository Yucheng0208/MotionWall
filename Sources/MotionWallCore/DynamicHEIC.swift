import Foundation

/// The schedule inside a dynamic HEIC's `apple_desktop` XMP tag (a base64 property list).
public enum HEICSchedule: Equatable, Sendable {
    public struct Solar: Equatable, Sendable {
        public var altitude, azimuth: Double
        public var index: Int
        public init(altitude: Double, azimuth: Double, index: Int) {
            self.altitude = altitude
            self.azimuth = azimuth
            self.index = index
        }
    }
    public struct Time: Equatable, Sendable {
        /// Fraction of the day, 0..<1.
        public var fraction: Double
        public var index: Int
        public init(fraction: Double, index: Int) {
            self.fraction = fraction
            self.index = index
        }
    }

    case solar([Solar])
    case time([Time])
    case appearance(light: Int, dark: Int)

    /// - Parameter tag: `solar`, `h24` or `apr`.
    public init?(tag: String, base64: String) {
        guard let data = Data(base64Encoded: base64, options: .ignoreUnknownCharacters),
              let root = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any]
        else { return nil }
        func number(_ v: Any?) -> Double? {
            (v as? Double) ?? (v as? Int).map(Double.init) ?? (v as? NSNumber)?.doubleValue
        }
        func index(_ v: Any?) -> Int? { number(v).flatMap { $0 >= 0 && $0 < 10_000 ? Int($0) : nil } }

        switch tag {
        case "solar":
            let items = (root["si"] as? [[String: Any]] ?? []).compactMap { d -> Solar? in
                guard let a = number(d["a"]), let z = number(d["z"]), let i = index(d["i"]) else { return nil }
                return Solar(altitude: a, azimuth: z, index: i)
            }
            guard !items.isEmpty else { return nil }
            self = .solar(items)
        case "h24":
            let items = (root["ti"] as? [[String: Any]] ?? []).compactMap { d -> Time? in
                guard let t = number(d["t"]), let i = index(d["i"]) else { return nil }
                return Time(fraction: t, index: i)
            }.sorted { $0.fraction < $1.fraction }
            guard !items.isEmpty else { return nil }
            self = .time(items)
        case "apr":
            guard let l = index(root["l"]), let d = index(root["d"]) else { return nil }
            self = .appearance(light: l, dark: d)
        default:
            return nil
        }
    }

    public func imageIndex(date: Date, calendar: Calendar = .current, latitude: Double, longitude: Double,
                           isDark: Bool) -> Int {
        switch self {
        case .appearance(let light, let dark):
            return isDark ? dark : light
        case .time(let items):
            let c = calendar.dateComponents([.hour, .minute, .second], from: date)
            let seconds = (c.hour ?? 0) * 3600 + (c.minute ?? 0) * 60 + (c.second ?? 0)
            let now = Double(seconds) / 86_400
            // Before the first entry, yesterday's last one is still showing.
            return (items.last { $0.fraction <= now } ?? items.last)?.index ?? 0
        case .solar(let items):
            let sun = Sun.position(date: date, latitude: latitude, longitude: longitude)
            return items.max { a, b in
                Sun.closeness(sun, (a.altitude, a.azimuth)) < Sun.closeness(sun, (b.altitude, b.azimuth))
            }?.index ?? 0
        }
    }
}

public enum Sun {
    /// Low-precision solar position (about a degree), in degrees; azimuth is clockwise from north.
    public static func position(date: Date, latitude: Double, longitude: Double) -> (altitude: Double, azimuth: Double) {
        let rad = Double.pi / 180
        let d = date.timeIntervalSince1970 / 86_400 + 2_440_587.5 - 2_451_545
        let g = (357.529 + 0.98560028 * d) * rad
        let q = 280.459 + 0.98564736 * d
        let lambda = (q + 1.915 * sin(g) + 0.020 * sin(2 * g)) * rad
        let e = (23.439 - 0.00000036 * d) * rad
        let ra = atan2(cos(e) * sin(lambda), cos(lambda))
        let dec = asin(sin(e) * sin(lambda))
        let gmst = (18.697374558 + 24.06570982441908 * d).truncatingRemainder(dividingBy: 24)
        let hour = (gmst * 15 + longitude) * rad - ra
        let lat = latitude * rad
        let altitude = asin(sin(lat) * sin(dec) + cos(lat) * cos(dec) * cos(hour))
        let azimuth = atan2(-sin(hour), tan(dec) * cos(lat) - sin(lat) * cos(hour)) / rad
        return (altitude / rad, azimuth < 0 ? azimuth + 360 : azimuth)
    }

    /// Cosine of the angle between two sky positions.
    static func closeness(_ a: (altitude: Double, azimuth: Double), _ b: (altitude: Double, azimuth: Double)) -> Double {
        let r = Double.pi / 180
        return sin(a.altitude * r) * sin(b.altitude * r)
            + cos(a.altitude * r) * cos(b.altitude * r) * cos((a.azimuth - b.azimuth) * r)
    }
}
