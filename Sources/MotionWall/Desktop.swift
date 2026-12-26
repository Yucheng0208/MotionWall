import AppKit
import ColorSync
import IOKit.ps
import MotionWallCore

extension NSScreen {
    var displayID: CGDirectDisplayID {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }

    /// Survives reboots and re-plugging, unlike `displayID`.
    var stableID: String {
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(displayID)?.takeRetainedValue() else { return "\(displayID)" }
        return CFUUIDCreateString(nil, uuid) as String
    }

    var pixelSize: CGSize {
        CGSize(width: frame.width * backingScaleFactor, height: frame.height * backingScaleFactor)
    }
}

/// One borderless window per display, above the system wallpaper and below the desktop icons.
@MainActor
final class DesktopController {
    private var windows: [String: NSWindow] = [:]
    var onOcclusionChange: () -> Void = {}
    private var observer: NSObjectProtocol?

    init() {
        observer = NotificationCenter.default.addObserver(
            forName: NSWindow.didChangeOcclusionStateNotification, object: nil, queue: .main
        ) { [weak self] note in
            let changed = note.object as? NSWindow
            MainActor.assumeIsolated {
                guard let self, let changed, self.windows.values.contains(changed) else { return }
                self.onOcclusionChange()
            }
        }
    }

    func update(state: AppState, conditions: PowerConditions, paused: Bool, coordinate: Coordinate) {
        var remaining = windows
        for screen in NSScreen.screens {
            let id = screen.stableID
            guard let wallpaper = state.wallpaper(forDisplay: id) else { continue }
            let window = remaining.removeValue(forKey: id) ?? makeWindow(on: screen)
            windows[id] = window
            if window.frame != screen.frame { window.setFrame(screen.frame, display: true) }
            if !window.isVisible { window.orderFrontRegardless() }
            var decision = PowerPolicy.decide(conditions, covered: !window.occlusionState.contains(.visible),
                                              settings: state.power)
            if paused && decision == .play { decision = .pause }
            (window.contentView as? WallpaperNSView)?.show(wallpaper, decision: decision, coordinate: coordinate)
        }
        for (id, window) in remaining {
            (window.contentView as? WallpaperNSView)?.stop()
            window.close()
            windows[id] = nil
        }
    }

    private func makeWindow(on screen: NSScreen) -> NSWindow {
        let window = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        window.ignoresMouseEvents = true
        window.canHide = false
        window.isReleasedWhenClosed = false
        window.isExcludedFromWindowsMenu = true
        window.isRestorable = false
        window.animationBehavior = .none
        window.hasShadow = false
        window.backgroundColor = .black
        window.contentView = WallpaperNSView(frame: CGRect(origin: .zero, size: screen.frame.size))
        window.setFrame(screen.frame, display: false)
        return window
    }
}

/// Watches battery, Low Power Mode, screen lock and display sleep.
@MainActor
final class ConditionMonitor {
    private(set) var conditions = PowerConditions()
    var onChange: () -> Void = {}
    private var locked = false
    private var asleep = false
    private var timer: Timer?

    init() {
        let local = NotificationCenter.default
        let workspace = NSWorkspace.shared.notificationCenter
        let distributed = DistributedNotificationCenter.default()
        observe(local, .NSProcessInfoPowerStateDidChange) { _ in }
        observe(workspace, NSWorkspace.screensDidSleepNotification) { $0.asleep = true }
        observe(workspace, NSWorkspace.screensDidWakeNotification) { $0.asleep = false }
        observe(distributed, Notification.Name("com.apple.screenIsLocked")) { $0.locked = true }
        observe(distributed, Notification.Name("com.apple.screenIsUnlocked")) { $0.locked = false }
        timer = Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        timer?.tolerance = 5
        refresh()
    }

    private func observe(_ center: NotificationCenter, _ name: Notification.Name,
                         _ change: @escaping @MainActor (ConditionMonitor) -> Void) {
        _ = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                change(self)
                self.refresh()
            }
        }
    }

    private func refresh() {
        var next = PowerConditions()
        next.lowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled
        next.inactive = locked || asleep
        if let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
           let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] {
            for item in list {
                guard let source = IOPSGetPowerSourceDescription(info, item)?.takeUnretainedValue() as? [String: Any],
                      source[kIOPSTypeKey] as? String == kIOPSInternalBatteryType else { continue }
                next.onBattery = source[kIOPSPowerSourceStateKey] as? String == kIOPSBatteryPowerValue
                if let now = source[kIOPSCurrentCapacityKey] as? Int, let full = source[kIOPSMaxCapacityKey] as? Int, full > 0 {
                    next.batteryPercent = now * 100 / full
                }
            }
        }
        guard next != conditions else { return }
        conditions = next
        onChange()
    }
}
