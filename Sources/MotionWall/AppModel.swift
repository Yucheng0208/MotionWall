import AppKit
import MotionWallCore
import ServiceManagement
import SwiftUI

enum Pane: CaseIterable, Identifiable {
    case library, collage, displays, lockScreen, settings
    var id: Pane { self }
    var title: L10n {
        switch self {
        case .library: return .library
        case .collage: return .collage
        case .displays: return .displays
        case .lockScreen: return .lockScreen
        case .settings: return .settings
        }
    }
    var symbol: String {
        switch self {
        case .library: return "photo.on.rectangle.angled"
        case .collage: return "rectangle.3.group"
        case .displays: return "display.2"
        case .lockScreen: return "lock"
        case .settings: return "gearshape"
        }
    }
}

@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()

    @Published var state: AppState {
        didSet {
            guard state != oldValue else { return }
            scheduleSave()
            if state.appearance != oldValue.appearance { applyAppearance() }
            refreshDesktop()
        }
    }
    @Published var section: Pane = .library
    @Published var draft = Wallpaper(name: "", source: .collage(Collage()))
    /// Template places of `draft` that have no file yet, and the template's full layer order.
    @Published private(set) var slots: [TemplateSlot] = []
    private var slotOrder: [UUID] = []
    @Published var paused = false { didSet { refreshDesktop() } }
    @Published var errorMessage: String?
    @Published private(set) var lockProgress: Double?
    /// The built-in wallpaper being created, and how far along it is.
    @Published private(set) var making: (starter: Starter, progress: Double)?
    /// False while the main window is closed or fully covered, so its previews can stop.
    @Published var windowVisible = false
    @Published private(set) var lockApplied = false
    @Published private(set) var screens = NSScreen.screens

    let updater = Updater()
    private let desktop = DesktopController()
    private let monitor = ConditionMonitor()
    private let lock = LockScreenController()
    private var saveTask: Task<Void, Never>?
    private static let stateURL = AppFolders.support.appendingPathComponent("state.json")

    private init() {
        var loaded = AppState()
        var problem: String?
        if let data = try? Data(contentsOf: Self.stateURL) {
            do {
                loaded = try JSONDecoder().decode(AppState.self, from: data)
                Self.trashUnusedMedia(keeping: loaded.referencedFiles)
            } catch {
                let backup = AppFolders.support.appendingPathComponent("state-unreadable-\(Int(Date().timeIntervalSince1970)).json")
                try? FileManager.default.moveItem(at: Self.stateURL, to: backup)
                problem = L10n.resetInvalidState.text(loaded.language)
            }
        }
        state = loaded
        errorMessage = problem

        desktop.onOcclusionChange = { [weak self] in self?.refreshDesktop() }
        monitor.onChange = { [weak self] in self?.refreshDesktop() }
        observe(NotificationCenter.default, NSApplication.didChangeScreenParametersNotification) { model in
            model.screens = NSScreen.screens
            model.refreshDesktop()
            if model.state.lockMode == .still { model.lock.reapplyStill() }
        }
        observe(NSWorkspace.shared.notificationCenter, NSWorkspace.activeSpaceDidChangeNotification) { model in
            if model.state.lockMode == .still { model.lock.reapplyStill() }
        }
    }

    private func observe(_ center: NotificationCenter, _ name: Notification.Name, _ action: @escaping @MainActor (AppModel) -> Void) {
        _ = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { if let self { action(self) } }
        }
    }

    func start() {
        applyAppearance()
        refreshDesktop()
        if state.lockMode == .still { lock.reapplyStill() }
        Task { await lock.repairVideo(title: state.wallpaper(state.lockWallpaper ?? state.defaultWallpaper)?.name ?? "MotionWall") }
    }

    // MARK: Helpers for views

    func t(_ key: L10n) -> String { key.text(state.language) }

    var coordinate: Coordinate {
        let hours = Double(TimeZone.current.secondsFromGMT()) / 3600
        return Coordinate(latitude: state.latitude ?? 25, longitude: state.longitude ?? min(max(hours * 15, -180), 180))
    }

    func binding(for id: UUID) -> Binding<Wallpaper>? {
        guard let current = state.wallpaper(id) else { return nil }
        return Binding(
            get: { self.state.wallpaper(id) ?? current },
            set: { new in
                if let index = self.state.wallpapers.firstIndex(where: { $0.id == id }) { self.state.wallpapers[index] = new }
            })
    }

    // MARK: Library

    func add(_ urls: [URL]) async {
        for url in urls {
            if WebAddress.isPage(url) || !url.isFileURL {
                addPage(url)
            } else if let file = await importFile(url) {
                append(Wallpaper(name: url.deletingPathExtension().lastPathComponent, source: .media(file)))
            }
        }
    }

    func addPage(_ url: URL) {
        guard let address = url.isFileURL ? url : WebAddress.parse(url.absoluteString) else {
            errorMessage = t(.invalidAddress)
            return
        }
        append(Wallpaper(name: WebAddress.title(address), source: .media(.web(address))))
    }

    private func append(_ wallpaper: Wallpaper) {
        state.wallpapers.append(wallpaper)
        if state.defaultWallpaper == nil { state.defaultWallpaper = wallpaper.id }
    }

    func use(_ starter: Starter) async {
        guard making == nil else { return }
        making = (starter, 0)
        defer { making = nil }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("MotionWall-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let screen = NSScreen.main?.pixelSize ?? CGSize(width: 2560, height: 1600)
            let movie = try await VideoExporter.export(starter, size: Geometry.encodeSize(screen, longestSide: 2560),
                                                       folder: folder, lengthened: false) { self.making = (starter, $0) }
            let wallpaper = Wallpaper(name: t(starter.title), source: .media(try await Media.importFile(movie)))
            append(wallpaper)
            setEverywhere(wallpaper.id)
        } catch {
            errorMessage = t(.exportFailed) + "\n" + error.localizedDescription
        }
    }

    /// For files that are copied in: everything except web pages.
    func importFile(_ url: URL) async -> MediaFile? {
        if WebAddress.isPage(url) || !url.isFileURL {
            errorMessage = t(.webNoCollage) + WebAddress.title(url)
            return nil
        }
        do {
            return try await Media.importFile(url)
        } catch let error as UnsupportedFile {
            errorMessage = t(.unsupportedFile) + error.name
        } catch {
            errorMessage = error.localizedDescription
        }
        return nil
    }

    func chooseFiles(photosOnly: Bool = false, multiple: Bool = true) -> [URL] {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = photosOnly ? [.image] : Media.openTypes
        panel.allowsMultipleSelection = multiple
        panel.canChooseDirectories = false
        return panel.runModal() == .OK ? panel.urls : []
    }

    func choosePage() -> URL? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.html]
        return panel.runModal() == .OK ? panel.url : nil
    }

    func setEverywhere(_ id: UUID) {
        var next = state
        next.defaultWallpaper = id
        next.perDisplay = [:]
        state = next
    }

    /// What the main display shows.
    var current: Wallpaper? {
        state.wallpaper(forDisplay: (NSScreen.main ?? screens.first)?.stableID ?? "")
    }

    var previewDecision: PlaybackDecision { windowVisible && !paused ? .play : .pause }

    func isActive(_ id: UUID) -> Bool {
        screens.contains { state.wallpaper(forDisplay: $0.stableID)?.id == id }
    }

    // MARK: Collage

    func newCollage() {
        draft = Wallpaper(name: "\(t(.collagePrefix)) \(state.wallpapers.count + 1)", source: .collage(Collage()))
        dropEmptySlots()
        section = .collage
    }

    func startCollage(from template: CollageTemplate) {
        newCollage()
        draft.name = t(template.title)
        use(template)
    }

    /// Moves the draft's files into the template in order; files beyond its places stay as they are.
    func use(_ template: CollageTemplate) {
        guard case .collage(var collage) = draft.source else { return }
        let places = template.slots
        var cells = zip(places, collage.cells).map { slot, cell in
            var cell = cell
            (cell.id, cell.frame, cell.rotation, cell.cornerRadius) = (slot.id, slot.frame, slot.rotation, slot.cornerRadius)
            return cell
        }
        slots = Array(places.dropFirst(cells.count))
        slotOrder = places.map(\.id)
        cells += collage.cells.dropFirst(places.count)
        collage.cells = cells
        collage.background = template.background
        draft.source = .collage(collage)
    }

    /// For layouts that place every cell themselves.
    func dropEmptySlots() { (slots, slotOrder) = ([], []) }

    /// Fills the given template place, or the next empty one. Returns the new cell, or nil when none is left.
    func fill(_ slot: UUID? = nil, with file: MediaFile) -> UUID? {
        guard case .collage(var collage) = draft.source,
              let index = slots.firstIndex(where: { $0.id == slot }) ?? slots.indices.first else { return nil }
        let place = slots.remove(at: index)
        collage.cells.insert(place.cell(with: file),
                             at: CollageTemplate.insertionIndex(of: place.id, order: slotOrder, in: collage.cells))
        draft.source = .collage(collage)
        return place.id
    }

    func edit(_ wallpaper: Wallpaper) {
        draft = wallpaper
        dropEmptySlots()
        section = .collage
    }

    func saveDraft(apply: Bool) {
        if draft.name.trimmingCharacters(in: .whitespaces).isEmpty { draft.name = t(.collagePrefix) }
        if let index = state.wallpapers.firstIndex(where: { $0.id == draft.id }) {
            state.wallpapers[index] = draft
        } else {
            state.wallpapers.append(draft)
        }
        if apply { setEverywhere(draft.id) }
    }

    // MARK: Lock Screen

    /// True while the system wallpaper is one of ours, whatever mode is selected now.
    var lockInUse: Bool { lock.isInUse }

    func applyLockScreen() async {
        guard lockProgress == nil, let wallpaper = state.wallpaper(state.lockWallpaper ?? state.defaultWallpaper) else { return }
        await runLockTask {
            switch self.state.lockMode {
            case .off: break
            case .still: try await self.lock.applyStill(wallpaper, at: self.state.lockFrame, coordinate: self.coordinate)
            case .video: try await self.lock.applyVideo(wallpaper, coordinate: self.coordinate) { self.lockProgress = $0 }
            }
        }
    }

    func restoreSystemWallpaper() async {
        guard lockProgress == nil else { return }
        await runLockTask { try await self.lock.restore() }
        if errorMessage == nil { state.lockMode = .off }
        lockApplied = false
    }

    private func runLockTask(_ work: @MainActor () async throws -> Void) async {
        lockProgress = 0
        lockApplied = false
        defer { lockProgress = nil }
        do {
            try await work()
            lockApplied = true
        } catch let error as SystemWallpaperError {
            switch error {
            case .notPrepared: errorMessage = t(.lockNotPrepared)
            case .malformed: errorMessage = t(.lockMalformed)
            case .changedDuringEdit: errorMessage = t(.lockChanged)
            }
        } catch LockScreenError.unsupportedMacOS {
            errorMessage = t(.lockNeeds26)
        } catch {
            errorMessage = t(.exportFailed) + "\n" + error.localizedDescription
        }
    }

    // MARK: Settings

    var launchAtLogin: Bool {
        get { SMAppService.mainApp.status == .enabled }
        set {
            objectWillChange.send()
            if newValue && loginNeedsApproval { return SMAppService.openSystemSettingsLoginItems() }
            do {
                if newValue { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    /// The user switched the login item off in System Settings, so only they can allow it again.
    var loginNeedsApproval: Bool { SMAppService.mainApp.status == .requiresApproval }

    private func applyAppearance() {
        switch state.appearance {
        case .system: NSApplication.shared.appearance = nil
        case .light: NSApplication.shared.appearance = NSAppearance(named: .aqua)
        case .dark: NSApplication.shared.appearance = NSAppearance(named: .darkAqua)
        }
    }

    private func refreshDesktop() {
        desktop.update(state: state, conditions: monitor.conditions, paused: paused, coordinate: coordinate)
    }

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
            if !Task.isCancelled { self?.saveNow() }
        }
    }

    func saveNow() {
        do {
            try AppFolders.create()
            try JSONEncoder().encode(state).write(to: Self.stateURL, options: .atomic)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Runs only at launch, when no unsaved collage can still be using a file.
    private static func trashUnusedMedia(keeping used: Set<String>) {
        // A settings file that could not be read may still list media, so keep everything for it.
        let saved = (try? FileManager.default.contentsOfDirectory(atPath: AppFolders.support.path)) ?? []
        guard !saved.contains(where: { $0.hasPrefix("state-unreadable-") }) else { return }
        let files = (try? FileManager.default.contentsOfDirectory(at: AppFolders.media, includingPropertiesForKeys: nil)) ?? []
        for file in files where !used.contains(file.lastPathComponent) {
            try? FileManager.default.trashItem(at: file, resultingItemURL: nil)
        }
    }
}
