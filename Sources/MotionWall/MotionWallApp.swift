import AppKit
import MotionWallCore
import SwiftUI

@main
struct MotionWallApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @ObservedObject private var model = AppModel.shared

    var body: some Scene {
        MenuBarExtra("MotionWall", systemImage: "play.rectangle.on.rectangle") {
            MenuContent().environmentObject(model)
        }
    }
}

/// The main window, created here rather than by a SwiftUI `Window` scene: SwiftUI may leave that
/// one closed at launch, and can only reopen it from a view that is already on screen.
@MainActor
enum MainWindow {
    private(set) static var window: NSWindow?

    static func show() {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        let window = window ?? make()
        self.window = window
        if window.isMiniaturized { window.deminiaturize(nil) }
        window.makeKeyAndOrderFront(nil)
        // Also when macOS does not let the app take focus from the one in front.
        window.orderFrontRegardless()
        app.activate(ignoringOtherApps: true)
    }

    private static func make() -> NSWindow {
        let host = NSHostingController(rootView: MainContent().environmentObject(AppModel.shared))
        host.sizingOptions = [.minSize]
        host.sceneBridgingOptions = [.toolbars] // WindowGuard sets the title.
        let window = NSWindow(contentViewController: host)
        window.identifier = NSUserInterfaceItemIdentifier("main")
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        window.toolbarStyle = .unified
        window.isReleasedWhenClosed = false
        window.isRestorable = false
        window.setContentSize(CGSize(width: 1180, height: 740))
        window.center()
        window.setFrameAutosaveName("MainWindow")
        return window
    }
}

private struct MainContent: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        RootView().background(WindowGuard(title: model.t(model.section.title)))
    }
}

/// Written at every launch, so a missing window can be explained without a debugger.
@MainActor
enum LaunchLog {
    static func write() {
        let app = NSApplication.shared
        var lines = ["macOS \(ProcessInfo.processInfo.operatingSystemVersionString)",
                     "policy \(app.activationPolicy().rawValue) active \(app.isActive) hidden \(app.isHidden)"]
        lines += NSScreen.screens.map { "screen \($0.frame) visible \($0.visibleFrame)" }
        if let window = MainWindow.window {
            lines.append("window \(window.frame) visible \(window.isVisible) on this space \(window.isOnActiveSpace) "
                         + "unobscured \(window.occlusionState.contains(.visible)) alpha \(window.alphaValue)")
        } else {
            lines.append("window not created (opened at login)")
        }
        let logs = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0].appendingPathComponent("Logs")
        try? lines.joined(separator: "\n").appending("\n")
            .write(to: logs.appendingPathComponent("MotionWall.log"), atomically: true, encoding: .utf8)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        let event = NSAppleEventManager.shared().currentAppleEvent
        let atLogin = event?.eventID == AEEventID(kAEOpenApplication)
            && event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == OSType(keyAELaunchedAsLogInItem)
        MainActor.assumeIsolated {
            AppModel.shared.start()
            if atLogin {
                // Apply the wallpapers without opening the main window.
                NSApplication.shared.setActivationPolicy(.accessory)
            } else {
                MainWindow.show()
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { LaunchLog.write() }
            // Updates without a click; used to test updating.
            if CommandLine.arguments.contains("--update") {
                Task {
                    await AppModel.shared.updater.check()
                    AppModel.shared.updater.install()
                }
            }
        }
    }
    /// Opening the app again (Finder, Dock, Spotlight) while it runs in the background.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        MainActor.assumeIsolated { MainWindow.show() }
        return false
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func applicationWillTerminate(_ notification: Notification) {
        MainActor.assumeIsolated { AppModel.shared.saveNow() }
    }
}

private struct MenuContent: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        Button(model.t(.open)) { MainWindow.show() }
        Button(model.t(model.paused ? .resumeAll : .pauseAll)) { model.paused.toggle() }
        if !model.state.wallpapers.isEmpty {
            Menu(model.t(.useOnAll)) {
                ForEach(model.state.wallpapers) { wallpaper in
                    Button(wallpaper.name) { model.setEverywhere(wallpaper.id) }
                }
            }
        }
        Toggle(model.t(.launchAtLogin), isOn: Binding(get: { model.launchAtLogin }, set: { model.launchAtLogin = $0 }))
        Divider()
        Button(model.t(.quit)) { NSApplication.shared.terminate(nil) }
    }
}

/// Keeps the main window on screen and at a usable size when displays, resolution or language
/// change, names it after the current pane, and hides the Dock icon while the window is closed.
struct WindowGuard: NSViewRepresentable {
    static let minimum = CGSize(width: 960, height: 560)
    var title: String

    func makeNSView(context: Context) -> GuardView { GuardView() }
    func updateNSView(_ view: GuardView, context: Context) {
        view.title = title
        view.repairSoon()
    }

    final class GuardView: NSView {
        var title = ""
        private var tokens: [NSObjectProtocol] = []

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            tokens.forEach { NotificationCenter.default.removeObserver($0) }
            tokens = []
            guard let window else { return }
            let center = NotificationCenter.default
            for (name, object) in [(NSApplication.didChangeScreenParametersNotification, nil),
                                   (NSWindow.didChangeScreenNotification, window)] as [(Notification.Name, NSWindow?)] {
                tokens.append(center.addObserver(forName: name, object: object, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated { self?.repairSoon() }
                })
            }
            tokens.append(center.addObserver(forName: NSWindow.didChangeOcclusionStateNotification, object: window, queue: .main) { [weak window] _ in
                MainActor.assumeIsolated { AppModel.shared.windowVisible = window?.occlusionState.contains(.visible) == true }
            })
            tokens.append(center.addObserver(forName: NSWindow.willCloseNotification, object: window, queue: .main) { _ in
                MainActor.assumeIsolated { _ = NSApplication.shared.setActivationPolicy(.accessory) }
            })
            repairSoon()
        }

        /// After the current layout pass, so SwiftUI's own sizing has finished.
        func repairSoon() {
            DispatchQueue.main.async { [weak self] in
                MainActor.assumeIsolated { self?.repair() }
            }
        }

        private func repair() {
            if let window, window.title != title { window.title = title }
            // Leave a window alone while the user is dragging it between displays.
            guard let window, !window.styleMask.contains(.fullScreen), !window.isMiniaturized,
                  NSEvent.pressedMouseButtons == 0,
                  let visible = (window.screen ?? NSScreen.main)?.visibleFrame else { return }
            let fixed = Geometry.windowFrame(window.frame, visible: visible, minimum: WindowGuard.minimum)
            if fixed != window.frame { window.setFrame(fixed, display: true) }
        }
    }
}
