import AppKit
import MotionWallCore
import SwiftUI

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @State private var columns = NavigationSplitViewVisibility.all

    var body: some View {
        NavigationSplitView(columnVisibility: $columns) {
            List(Pane.allCases, selection: Binding(get: { model.section }, set: { if let new = $0 { model.section = new } })) { section in
                Label(model.t(section.title), systemImage: section.symbol).tag(section)
            }
            .navigationSplitViewColumnWidth(min: 160, ideal: 180, max: 240)
            .toolbar(removing: .sidebarToggle)
        } detail: {
            Group {
                switch model.section {
                case .library: LibraryView()
                case .collage: CollageEditor()
                case .displays: DisplaysView()
                case .lockScreen: LockScreenView()
                case .settings: SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle(model.t(model.section.title))
            .toolbar {
                // Our own: SwiftUI adds one only to windows it creates itself.
                ToolbarItem(placement: .navigation) {
                    Button { withAnimation { columns = columns == .detailOnly ? .all : .detailOnly } } label: {
                        Label(model.t(.toggleSidebar), systemImage: "sidebar.left")
                    }
                }
            }
        }
        .frame(minWidth: WindowGuard.minimum.width, minHeight: WindowGuard.minimum.height - 30)
        .alert(model.t(.error), isPresented: Binding(get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } })) {
            Button(model.t(.done)) { model.errorMessage = nil }
        } message: {
            Text(model.errorMessage ?? "")
        }
    }
}

extension Scaling {
    var title: L10n {
        switch self {
        case .fill: return .fill
        case .fit: return .fit
        case .stretch: return .stretch
        case .center: return .center
        }
    }
}

struct ScalingPicker: View {
    @EnvironmentObject private var model: AppModel
    @Binding var scaling: Scaling

    var body: some View {
        Picker(model.t(.scaling), selection: $scaling) {
            ForEach(Scaling.allCases, id: \.self) { Text(model.t($0.title)).tag($0) }
        }
    }
}

/// A rendered still of a wallpaper.
struct FrameImage: View {
    @EnvironmentObject private var model: AppModel
    let wallpaper: Wallpaper
    var seconds: Double = 0
    @State private var image: CGImage?

    private struct Key: Equatable {
        let source: WallpaperSource
        let scaling: Scaling
        let seconds: Double
    }

    var body: some View {
        ZStack {
            Color.black
            if let image { Image(decorative: image, scale: 1).resizable() } else { ProgressView().controlSize(.small) }
        }
        .aspectRatio(16.0 / 10, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .task(id: Key(source: wallpaper.source, scaling: wallpaper.scaling, seconds: seconds)) {
            if image != nil { try? await Task.sleep(for: .milliseconds(80)) } // Skip frames while a slider moves.
            guard !Task.isCancelled else { return }
            let result = await FrameRenderer(wallpaper, coordinate: model.coordinate)
                .image(size: CGSize(width: 640, height: 400), at: seconds, pickHEICIndex: wallpaper.isSingleHEIC)
            if !Task.isCancelled { image = result }
        }
    }
}

/// Picks one frame of a video, GIF, dynamic HEIC or collage.
struct FramePicker: View {
    @EnvironmentObject private var model: AppModel
    let wallpaper: Wallpaper
    @Binding var seconds: Double
    @State private var length = 0.0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            FrameImage(wallpaper: wallpaper, seconds: seconds)
            if length > 0 {
                HStack {
                    if wallpaper.isSingleHEIC {
                        Slider(value: $seconds, in: 0...length, step: 1).labelsHidden().accessibilityLabel(model.t(.frame))
                        Text("\(Int(seconds) + 1) / \(Int(length) + 1)").monospacedDigit()
                    } else {
                        Slider(value: $seconds, in: 0...length).labelsHidden().accessibilityLabel(model.t(.frame))
                        Text(String(format: "%.2f s", seconds)).monospacedDigit()
                    }
                }
            }
        }
        .task(id: wallpaper.source) {
            var longest = 0.0
            for file in wallpaper.source.files where wallpaper.isSingleHEIC || file.kind.isAnimated {
                longest = max(longest, await Media.length(of: file))
            }
            guard !Task.isCancelled else { return }
            length = longest
            if seconds > longest { seconds = 0 }
        }
    }
}

// MARK: - Library

struct LibraryView: View {
    @EnvironmentObject private var model: AppModel
    @State private var selection: UUID?
    @State private var dropping = false
    @State private var addingPage = false

    var body: some View {
        HStack(spacing: 0) {
            ScrollView {
                if model.state.wallpapers.isEmpty {
                    ContentUnavailableView {
                        Label(model.t(.emptyLibrary), systemImage: "photo.on.rectangle.angled")
                    } description: {
                        Text(model.t(.emptyLibraryHint))
                    } actions: {
                        HStack {
                            Button(model.t(.add), action: chooseFiles).buttonStyle(.borderedProminent)
                            Button(model.t(.addWeb)) { addingPage = true }
                            Button(model.t(.newCollage)) { model.newCollage() }
                        }
                        .controlSize(.large)
                        .fixedSize()
                    }
                    .padding(.top, 80)
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 190, maximum: 320), spacing: 16)], spacing: 16) {
                        ForEach(model.state.wallpapers) { card($0) }
                    }
                    .padding(20)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay {
                if dropping {
                    RoundedRectangle(cornerRadius: 12).strokeBorder(Color.accentColor, lineWidth: 3)
                        .overlay(Text(model.t(.dropHint)).font(.title2).padding().background(.regularMaterial, in: Capsule()))
                        .padding(8)
                }
            }
            .dropDestination(for: URL.self) { urls, _ in
                Task { await model.add(urls) }
                return true
            } isTargeted: { dropping = $0 }

            if let selection, let binding = model.binding(for: selection) {
                Divider()
                WallpaperInspector(wallpaper: binding).id(selection).frame(width: 290)
            }
        }
        .sheet(isPresented: $addingPage) { AddPageSheet() }
        .toolbar {
            Button { addingPage = true } label: { Label(model.t(.addWeb), systemImage: "globe") }
            Button { model.newCollage() } label: { Label(model.t(.newCollage), systemImage: "rectangle.3.group") }
            Button(action: chooseFiles) { Label(model.t(.add), systemImage: "plus") }
        }
    }

    private func chooseFiles() {
        let urls = model.chooseFiles()
        Task { await model.add(urls) }
    }

    private func card(_ wallpaper: Wallpaper) -> some View {
        Button { selection = wallpaper.id } label: {
            VStack(alignment: .leading, spacing: 6) {
                FrameImage(wallpaper: wallpaper)
                    .overlay(alignment: .topTrailing) {
                        if model.isActive(wallpaper.id) {
                            Text(model.t(.active)).font(.caption).padding(.horizontal, 8).padding(.vertical, 3)
                                .background(.regularMaterial, in: Capsule()).padding(6)
                        }
                    }
                    .overlay {
                        if selection == wallpaper.id {
                            RoundedRectangle(cornerRadius: 8).strokeBorder(Color.accentColor, lineWidth: 3)
                        }
                    }
                Text(wallpaper.name).lineLimit(1).truncationMode(.middle)
            }
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(model.t(.useOnAll)) { model.setEverywhere(wallpaper.id) }
            if case .collage = wallpaper.source { Button(model.t(.edit)) { model.edit(wallpaper) } }
            Button(model.t(.delete), role: .destructive) { model.state.remove(wallpaper.id) }
        }
    }
}

struct AddPageSheet: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(model.t(.addWeb)).font(.headline)
            TextField("https://", text: $text).textFieldStyle(.roundedBorder).onSubmit(add)
                .accessibilityLabel(model.t(.webAddress))
            Text(model.t(.webHint)).font(.callout).foregroundStyle(.secondary)
            HStack {
                Button(model.t(.chooseHTML)) {
                    guard let url = model.choosePage() else { return }
                    model.addPage(url)
                    dismiss()
                }
                Spacer()
                Button(model.t(.cancel), role: .cancel) { dismiss() }.keyboardShortcut(.cancelAction)
                Button(model.t(.add), action: add).keyboardShortcut(.defaultAction).disabled(WebAddress.parse(text) == nil)
            }
        }
        .padding(20)
        .frame(width: 460)
    }

    private func add() {
        guard let url = WebAddress.parse(text) else { return }
        model.addPage(url)
        dismiss()
    }
}

/// Address and Light/Dark choice for one web wallpaper.
struct PageSettings: View {
    @EnvironmentObject private var model: AppModel
    @Binding var wallpaper: Wallpaper
    let page: MediaFile
    @State private var text = ""

    var body: some View {
        if let address = page.address, address.isFileURL {
            LabeledContent(model.t(.webAddress), value: address.lastPathComponent)
        } else {
            TextField(model.t(.webAddress), text: $text)
                .onAppear { text = page.address?.absoluteString ?? "" }
                .onSubmit {
                    guard let url = WebAddress.parse(text) else { return model.errorMessage = model.t(.invalidAddress) }
                    change { $0.address = url }
                }
        }
        Picker(model.t(.pageAppearance), selection: Binding(
            get: { page.pageAppearance ?? .system }, set: { new in change { $0.pageAppearance = new } })) {
            Text(model.t(.followSystem)).tag(AppearanceMode.system)
            Text(model.t(.light)).tag(AppearanceMode.light)
            Text(model.t(.dark)).tag(AppearanceMode.dark)
        }
        Text(model.t(.webHint)).font(.caption).foregroundStyle(.secondary)
    }

    private func change(_ edit: (inout MediaFile) -> Void) {
        var next = page
        edit(&next)
        wallpaper.source = .media(next)
    }
}

struct WallpaperInspector: View {
    @EnvironmentObject private var model: AppModel
    @Binding var wallpaper: Wallpaper

    private enum StillChoice: Hashable { case current, frame, photo }

    private var stillChoice: Binding<StillChoice> {
        Binding {
            switch wallpaper.powerStill {
            case .currentFrame: return .current
            case .frame: return .frame
            case .photo: return .photo
            }
        } set: { choice in
            switch choice {
            case .current: wallpaper.powerStill = .currentFrame
            case .frame: wallpaper.powerStill = .frame(0)
            case .photo: choosePhoto()
            }
        }
    }

    var body: some View {
        Form {
            Section {
                WallpaperPreview(wallpaper: wallpaper, coordinate: model.coordinate)
                    .aspectRatio(16.0 / 10, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                TextField(model.t(.rename), text: $wallpaper.name)
                if case .collage = wallpaper.source {
                    Button(model.t(.edit)) { model.edit(wallpaper) }
                } else if let page = wallpaper.webPage {
                    PageSettings(wallpaper: $wallpaper, page: page)
                } else {
                    ScalingPicker(scaling: $wallpaper.scaling)
                }
                Button(model.t(.useOnAll)) { model.setEverywhere(wallpaper.id) }.buttonStyle(.borderedProminent)
            }
            Section(model.t(.powerSaving)) {
                Picker(model.t(.powerStill), selection: stillChoice) {
                    Text(model.t(.currentFrame)).tag(StillChoice.current)
                    if !wallpaper.isWeb { Text(model.t(.chosenFrame)).tag(StillChoice.frame) }
                    Text(model.t(.customPhoto)).tag(StillChoice.photo)
                }
                .pickerStyle(.radioGroup)
                switch wallpaper.powerStill {
                case .currentFrame: EmptyView()
                case .frame(let seconds):
                    FramePicker(wallpaper: wallpaper, seconds: Binding(get: { seconds }, set: { wallpaper.powerStill = .frame($0) }))
                case .photo(let photo):
                    FrameImage(wallpaper: Wallpaper(name: "", source: .media(photo)))
                    Button(model.t(.choosePhoto)) { choosePhoto() }
                }
                Text(model.t(.powerStillHint)).font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private func choosePhoto() {
        guard let url = model.chooseFiles(photosOnly: true, multiple: false).first else { return }
        Task {
            if let photo = await model.importFile(url) { wallpaper.powerStill = .photo(photo) }
        }
    }
}

// MARK: - Displays

struct DisplaysView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        Form {
            Section {
                wallpaperPicker(model.t(.defaultWallpaper), none: .none, selection: $model.state.defaultWallpaper)
            }
            ForEach(model.screens, id: \.stableID) { screen in
                let id = screen.stableID
                Section(screen.localizedName) {
                    LabeledContent(model.t(.display), value: "\(Int(screen.pixelSize.width)) × \(Int(screen.pixelSize.height))")
                    wallpaperPicker(model.t(.library), none: .sameAsDefault, selection: Binding(
                        get: { model.state.perDisplay[id] }, set: { model.state.perDisplay[id] = $0 }))
                    if let wallpaper = model.state.wallpaper(forDisplay: id) {
                        WallpaperPreview(wallpaper: wallpaper, decision: .pause, coordinate: model.coordinate)
                            .aspectRatio(screen.frame.width / max(screen.frame.height, 1), contentMode: .fit)
                            .frame(maxHeight: 180)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private func wallpaperPicker(_ title: String, none: L10n, selection: Binding<UUID?>) -> some View {
        Picker(title, selection: selection) {
            Text(model.t(none)).tag(UUID?.none)
            ForEach(model.state.wallpapers) { Text($0.name).tag(UUID?.some($0.id)) }
        }
    }
}

// MARK: - Lock Screen

struct LockScreenView: View {
    @EnvironmentObject private var model: AppModel

    private var source: Wallpaper? { model.state.wallpaper(model.state.lockWallpaper ?? model.state.defaultWallpaper) }

    var body: some View {
        Form {
            Section {
                Picker(model.t(.lockScreen), selection: $model.state.lockMode) {
                    Text(model.t(.lockOff)).tag(LockScreenMode.off)
                    Text(model.t(.lockStill)).tag(LockScreenMode.still)
                    Text(model.t(.lockVideo)).tag(LockScreenMode.video)
                }
                .pickerStyle(.radioGroup)
                Text(model.t(.lockExplain)).font(.callout).foregroundStyle(.secondary)
                if model.state.lockMode == .video {
                    Text(model.t(.lockVideoExplain)).font(.callout).foregroundStyle(.secondary)
                    if !LockScreenController.supportsVideo {
                        Label(model.t(.lockNeeds26), systemImage: "exclamationmark.triangle")
                    }
                    if source?.isWeb == true {
                        Label(model.t(.webLockStillOnly), systemImage: "exclamationmark.triangle")
                    }
                }
            }
            .disabled(model.lockProgress != nil)

            if model.state.lockMode != .off {
                Section {
                    Picker(model.t(.lockSource), selection: $model.state.lockWallpaper) {
                        Text(model.t(.sameAsDefault)).tag(UUID?.none)
                        ForEach(model.state.wallpapers) { Text($0.name).tag(UUID?.some($0.id)) }
                    }
                    if let source {
                        if model.state.lockMode == .still {
                            FramePicker(wallpaper: source, seconds: $model.state.lockFrame).frame(maxWidth: 480)
                        } else {
                            WallpaperPreview(wallpaper: source, coordinate: model.coordinate)
                                .aspectRatio(16.0 / 10, contentMode: .fit).frame(maxWidth: 480)
                        }
                    }
                }
                .disabled(model.lockProgress != nil)
            }

            Section {
                if let progress = model.lockProgress {
                    ProgressView(value: progress) { Text(model.t(.preparing)) }
                } else {
                    HStack {
                        Button(model.t(.apply)) { Task { await model.applyLockScreen() } }
                            .buttonStyle(.borderedProminent)
                            .disabled(model.state.lockMode == .off || source == nil
                                      || (model.state.lockMode == .video && (!LockScreenController.supportsVideo || source?.isWeb == true)))
                        Button(model.t(.restoreSystem)) { Task { await model.restoreSystemWallpaper() } }
                    }
                    if model.lockApplied { Label(model.t(.lockApplied), systemImage: "checkmark.circle") }
                }
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Settings

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        Form {
            Section(model.t(.general)) {
                Picker(model.t(.language), selection: $model.state.language) {
                    Text(model.t(.followSystem)).tag(AppLanguage.system)
                    ForEach(AppLanguage.concrete, id: \.self) { Text($0.nativeName).tag($0) }
                }
                Picker(model.t(.appearance), selection: $model.state.appearance) {
                    Text(model.t(.followSystem)).tag(AppearanceMode.system)
                    Text(model.t(.light)).tag(AppearanceMode.light)
                    Text(model.t(.dark)).tag(AppearanceMode.dark)
                }
                Toggle(model.t(.launchAtLogin), isOn: Binding(get: { model.launchAtLogin }, set: { model.launchAtLogin = $0 }))
                Text(model.t(.loginHint)).font(.caption).foregroundStyle(.secondary)
                if model.loginNeedsApproval {
                    LabeledContent(model.t(.loginApproval)) { Button(model.t(.openLoginItems)) { model.launchAtLogin = true } }
                }
            }
            Section(model.t(.powerSaving)) {
                Toggle(model.t(.saveLowPower), isOn: $model.state.power.saveInLowPowerMode)
                Toggle(model.t(.saveOnBattery), isOn: $model.state.power.saveOnBattery)
                Toggle(thresholdTitle, isOn: $model.state.power.saveBelowThreshold)
                if model.state.power.saveBelowThreshold {
                    Slider(value: Binding(get: { Double(model.state.power.batteryThreshold) },
                                          set: { model.state.power.batteryThreshold = Int($0) }), in: 5...95, step: 5)
                }
                Toggle(model.t(.pauseCovered), isOn: $model.state.power.pauseWhenCovered)
            }
            Section(model.t(.location)) {
                coordinateField(.latitude, value: $model.state.latitude, limit: 90)
                coordinateField(.longitude, value: $model.state.longitude, limit: 180)
                Text(model.t(.locationHint)).font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private var thresholdTitle: String { model.t(.saveBelow) + " \(model.state.power.batteryThreshold)%" }

    private func coordinateField(_ key: L10n, value: Binding<Double?>, limit: Double) -> some View {
        TextField(model.t(key), value: Binding(get: { value.wrappedValue }, set: { new in
            value.wrappedValue = new.map { min(max($0, -limit), limit) }
        }), format: .number)
    }
}
