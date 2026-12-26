import Foundation

public struct PowerSettings: Codable, Equatable, Sendable {
    public var saveInLowPowerMode = true
    public var saveOnBattery = false
    public var saveBelowThreshold = true
    public var batteryThreshold = 20
    public var pauseWhenCovered = true
    public init() {}
}

public struct PowerConditions: Equatable, Sendable {
    public var lowPowerMode = false
    public var onBattery = false
    public var batteryPercent: Int?
    /// Screen locked or displays asleep.
    public var inactive = false
    public init() {}
}

public enum PlaybackDecision: Equatable, Sendable {
    case play, pause, powerSave
}

public enum PowerPolicy {
    public static func decide(_ c: PowerConditions, covered: Bool, settings s: PowerSettings) -> PlaybackDecision {
        if s.saveInLowPowerMode && c.lowPowerMode { return .powerSave }
        if c.onBattery {
            if s.saveOnBattery { return .powerSave }
            if s.saveBelowThreshold, let percent = c.batteryPercent, percent <= s.batteryThreshold { return .powerSave }
        }
        if c.inactive || (covered && s.pauseWhenCovered) { return .pause }
        return .play
    }
}
