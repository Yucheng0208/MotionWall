import AppKit
import MotionWallCore
import SwiftUI

@main
struct MotionWallApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @ObservedObject private var model = AppModel.shared

    var body: some Scene {
        Window("MotionWall", id: "main") {
            RootView()
                .environmentObject(model)
                .background(WindowGuard(language: model.state.language))
        }
        .defaultSize(width: 1040, height: 680)
        .windowResizability(.contentMinSize)

        MenuBarExtra {
            MenuContent().environmentObject(model)
        } label: {
            MenuBarLabel()
        }
    }
}

/// Opens the main window from anywhere. SwiftUI may skip it at launch (for example when it was
/// closed before the last quit) and hands out `openWindow` only inside a view.
@MainActor
enum MainWindow {
    static var openScene: (() -> Void)?

    static var current: NSWindow? {
        NSApplication.shared.windows.first { $0.identifier?.rawValue.hasPrefix("main") == true }
    }

    static func show() {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        openScene?()
        if let window = current {
            if window.isMiniaturized { window.deminiaturize(nil) }
            window.makeKeyAndOrderFront(nil)
        }
        app.activate(ignoringOtherApps: true)
    }
}

/// Always present, so it is where `openWindow` is picked up.
private struct MenuBarLabel: View {
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Image(systemName: "play.rectangle.on.rectangle")
            .accessibilityLabel("MotionWall")
            .onAppear { MainWindow.openScene = { openWindow(id: "main") } }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        let event = NSAppleEventManager.shared().currentAppleEvent
        let atLogin = event?.eventID == AEEventID(kAEOpenApplication)
            && event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == OSType(keyAELaunchedAsLogInItem)
        MainActor.assumeIsolated {
            AppModel.shared.start()
            guard atLogin else {
                // After SwiftUI has finished setting up its scenes.
                DispatchQueue.main.async { MainWindow.show() }
                return
            }
            // Apply the wallpapers without opening the main window.
            NSApplication.shared.setActivationPolicy(.accessory)
            MainWindow.current?.close()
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
/// change, and hides the Dock icon while the window is closed.
struct WindowGuard: NSViewRepresentable {
    static let minimum = CGSize(width: 880, height: 560)
    var language: AppLanguage

    func makeNSView(context: Context) -> GuardView { GuardView() }
    func updateNSView(_ view: GuardView, context: Context) { view.repairSoon() }

    final class GuardView: NSView {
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
            // Leave a window alone while the user is dragging it between displays.
            guard let window, !window.styleMask.contains(.fullScreen), !window.isMiniaturized,
                  NSEvent.pressedMouseButtons == 0,
                  let visible = (window.screen ?? NSScreen.main)?.visibleFrame else { return }
            let fixed = Geometry.windowFrame(window.frame, visible: visible, minimum: WindowGuard.minimum)
            if fixed != window.frame { window.setFrame(fixed, display: true) }
        }
    }
}
