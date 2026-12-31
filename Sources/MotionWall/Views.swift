import AppKit
import MotionWallCore
import SwiftUI

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @State private var columns = NavigationSplitViewVisibility.all

    var body: some View {
        NavigationSplitView(columnVisibility: $columns) {
            List(Pane.allCases, selection: Binding(get: { model.section }, set: { if let new = $0 { model.section = new } })) { section in
                // Large text and targets, so the sidebar is easy to read and to hit.
                HStack(spacing: 14) {
                    SymbolTile(symbol: section.symbol, color: section.color, size: 36)
                    Text(model.t(section.title)).font(.system(size: 18, weight: .semibold))
                }
                .padding(.vertical, 8)
                .tag(section)
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                HStack(spacing: 10) {
                    Logo(size: 50)
                    Text("MotionWall").font(.system(size: 22, weight: .bold, design: .rounded)).lineLimit(1).fixedSize()
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14).padding(.vertical, 8)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) { NowPlaying().padding(10) }
            .toolbar(removing: .sidebarToggle)
            .frame(minWidth: 260)
            .navigationSplitViewColumnWidth(min: 260, ideal: 272, max: 340)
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
            .toolbar {
                // Our own: SwiftUI adds one only to windows it creates itself.
                ToolbarItem(placement: .navigation) {
                    Button { withAnimation { columns = columns == .detailOnly ? .all : .detailOnly } } label: {
                        Label(model.t(.toggleSidebar), systemImage: "sidebar.left")
                    }
                }
            }
        }
        .tint(Brand.violet)
        .frame(minWidth: WindowGuard.minimum.width, minHeight: WindowGuard.minimum.height - 30)
        .alert(model.t(.error), isPresented: Binding(get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } })) {
            Button(model.t(.done)) { model.errorMessage = nil }
        } message: {
            Text(model.errorMessage ?? "")
        }
    }
}

/// The small player at the bottom of the sidebar.
private struct NowPlaying: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        HStack(spacing: 12) {
            if let current = model.current {
                FrameImage(wallpaper: current, cornerRadius: 8).frame(width: 64, height: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text(current.name).font(.system(size: 15, weight: .semibold)).lineLimit(1)
                    Text(model.t(model.paused ? .pausedState : .nowPlaying)).font(.system(size: 14)).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 0)
                Button { model.paused.toggle() } label: {
                    Image(systemName: model.paused ? "play.fill" : "pause.fill").font(.system(size: 20)).frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(model.t(model.paused ? .resumeAll : .pauseAll))
                .accessibilityLabel(model.t(model.paused ? .resumeAll : .pauseAll))
            } else {
                Image(systemName: "photo.on.rectangle.angled").foregroundStyle(.secondary)
                Text(model.t(.noWallpaper)).font(.system(size: 15)).foregroundStyle(.secondary)
                Spacer(minLength: 0)
            }
        }
        .padding(10)
        .frame(minHeight: 64)
        .background(.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

extension Pane {
    var color: Color {
        switch self {
        case .library: return Brand.violet
        case .collage: return Brand.pink
        case .displays: return Brand.cyan
        case .lockScreen: return .orange
        case .settings: return .gray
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
    var cornerRadius: CGFloat = 10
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
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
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
    var showsImage = true
    @State private var length = 0.0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if showsImage { FrameImage(wallpaper: wallpaper, seconds: seconds) }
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

// MARK: - Library details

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
    let close: () -> Void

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
                HStack {
                    Text(model.t(.details)).font(.headline)
                    Spacer()
                    Button(action: close) { Image(systemName: "xmark.circle.fill").font(.title3).foregroundStyle(.secondary) }
                        .buttonStyle(.plain).help(model.t(.close)).accessibilityLabel(model.t(.close))
                }
                WallpaperPreview(wallpaper: wallpaper, decision: model.previewDecision, coordinate: model.coordinate)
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
    /// Nil edits the default used by every display without its own choice.
    @State private var display: String?

    private var choice: UUID? { display == nil ? model.state.defaultWallpaper : display.flatMap { model.state.perDisplay[$0] } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(model.t(.displaysHint)).foregroundStyle(.secondary)
                arrangement
                    .frame(height: 260)
                    .padding(18)
                    .frame(maxWidth: .infinity)
                    .card(cornerRadius: 22)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        pill(model.t(.allDisplays), symbol: "rectangle.on.rectangle", id: nil)
                        ForEach(model.screens, id: \.stableID) { pill($0.localizedName, symbol: "display", id: $0.stableID) }
                    }
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150, maximum: 240), spacing: 14)], spacing: 14) {
                    option(nil)
                    ForEach(model.state.wallpapers) { option($0) }
                }
            }
            .padding(24)
        }
        .onChange(of: model.screens) { _, screens in
            if let display, !screens.contains(where: { $0.stableID == display }) { self.display = nil }
        }
    }

    /// The displays where they really are, to scale.
    private var arrangement: some View {
        GeometryReader { proxy in
            let frames = model.screens.map(\.frame)
            let all = frames.dropFirst().reduce(frames.first ?? .zero) { $0.union($1) }
            let scale = min(proxy.size.width / max(all.width, 1), proxy.size.height / max(all.height, 1))
            ForEach(model.screens, id: \.stableID) { screen in
                let f = screen.frame
                monitor(screen)
                    .frame(width: max(f.width * scale - 8, 1), height: max(f.height * scale - 8, 1))
                    .position(x: proxy.size.width / 2 + (f.midX - all.midX) * scale,
                              y: proxy.size.height / 2 - (f.midY - all.midY) * scale) // AppKit's y points up.
            }
        }
    }

    private func monitor(_ screen: NSScreen) -> some View {
        let id = screen.stableID
        let isOn = display == id || display == nil && model.state.perDisplay[id] == nil
        return Button { display = id } label: {
            ZStack {
                Color.black
                if let wallpaper = model.state.wallpaper(forDisplay: id) {
                    WallpaperPreview(wallpaper: wallpaper, decision: model.previewDecision, coordinate: model.coordinate)
                } else {
                    Image(systemName: "photo").font(.largeTitle).foregroundStyle(.white.opacity(0.4))
                }
            }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(screen.localizedName).font(.caption.weight(.semibold))
                    Text("\(Int(screen.pixelSize.width)) × \(Int(screen.pixelSize.height))").font(.caption2).opacity(0.8)
                }
                .lineLimit(1)
                .foregroundStyle(.white)
                .padding(.horizontal, 9).padding(.vertical, 6)
                .background(.black.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))
                .padding(8)
            }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(isOn ? AnyShapeStyle(Brand.gradient) : AnyShapeStyle(.primary.opacity(0.25)), lineWidth: isOn ? 3 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(screen.localizedName)
    }

    private func pill(_ title: String, symbol: String, id: String?) -> some View {
        let isOn = display == id
        return Button { display = id } label: {
            Label(title, systemImage: symbol).font(.callout.weight(.medium)).fixedSize()
                .padding(.horizontal, 12).padding(.vertical, 6)
                .foregroundStyle(isOn ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                .background(isOn ? AnyShapeStyle(Brand.gradient) : AnyShapeStyle(.primary.opacity(0.06)), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func option(_ wallpaper: Wallpaper?) -> some View {
        let isOn = choice == wallpaper?.id
        return Button {
            if let display { model.state.perDisplay[display] = wallpaper?.id } else { model.state.defaultWallpaper = wallpaper?.id }
        } label: {
            VStack(spacing: 0) {
                if let wallpaper {
                    FrameImage(wallpaper: wallpaper, cornerRadius: 0)
                } else {
                    Color.primary.opacity(0.05).aspectRatio(16.0 / 10, contentMode: .fit)
                        .overlay(Image(systemName: display == nil ? "nosign" : "arrow.uturn.backward").font(.title2).foregroundStyle(.secondary))
                }
                HStack {
                    Text(wallpaper?.name ?? model.t(display == nil ? .none : .sameAsDefault)).font(.caption.weight(.medium)).lineLimit(1)
                    Spacer(minLength: 0)
                    if isOn { Image(systemName: "checkmark.circle.fill").foregroundStyle(Brand.violet) }
                }
                .padding(.horizontal, 10).padding(.vertical, 8)
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .card(cornerRadius: 14, highlighted: isOn)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

// MARK: - Lock Screen

struct LockScreenView: View {
    @EnvironmentObject private var model: AppModel

    private var source: Wallpaper? { model.state.wallpaper(model.state.lockWallpaper ?? model.state.defaultWallpaper) }
    private var canApply: Bool {
        switch model.state.lockMode {
        case .off: return false
        case .still: return source != nil
        case .video: return source != nil && source?.isWeb == false && LockScreenController.supportsVideo
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                mock
                HStack(spacing: 14) {
                    modeCard(.off, "lock.slash", .lockOff, .lockOffHint)
                    modeCard(.still, "photo", .lockStill, .lockStillHint)
                    modeCard(.video, "play.circle", .lockVideo, .lockVideoHint)
                }
                .disabled(model.lockProgress != nil)
                if model.state.lockMode != .off {
                    options
                } else if model.lockProgress != nil {
                    ProgressView()
                } else if model.lockInUse {
                    restoreButton
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text(model.t(.lockExplain))
                    if model.state.lockMode == .video { Text(model.t(.lockVideoExplain)) }
                }
                .font(.callout).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: 760)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
    }

    /// Roughly what the Lock Screen will look like.
    private var mock: some View {
        ZStack {
            StarterPreview(starter: .night, isPlaying: false)
            if model.state.lockMode != .off, let source {
                if model.state.lockMode == .still {
                    GeometryReader { proxy in
                        FrameImage(wallpaper: source, seconds: model.state.lockFrame, cornerRadius: 0)
                            .aspectRatio(contentMode: .fill)
                            .frame(width: proxy.size.width, height: proxy.size.height).clipped()
                    }
                } else {
                    WallpaperPreview(wallpaper: source, decision: model.previewDecision, coordinate: model.coordinate)
                }
            }
        }
        .overlay(alignment: .top) {
            TimelineView(.everyMinute) { timeline in
                let locale = Locale(identifier: model.state.language.resolved().rawValue)
                VStack(spacing: 0) {
                    Text(timeline.date.formatted(.dateTime.weekday(.wide).month().day().locale(locale))).font(.headline)
                    Text(timeline.date.formatted(.dateTime.hour(.defaultDigits(amPM: .omitted)).minute().locale(locale)))
                        .font(.system(size: 64, weight: .bold, design: .rounded))
                }
                .foregroundStyle(.white).shadow(color: .black.opacity(0.35), radius: 8).padding(.top, 22)
            }
        }
        .overlay(alignment: .bottom) {
            VStack(spacing: 6) {
                Image(systemName: "person.crop.circle.fill").font(.system(size: 34))
                Capsule().fill(.white.opacity(0.28)).frame(width: 120, height: 20)
            }
            .foregroundStyle(.white.opacity(0.9)).shadow(color: .black.opacity(0.3), radius: 6).padding(.bottom, 18)
        }
        .frame(width: 528, height: 330)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(.black.opacity(0.85), lineWidth: 6))
        .shadow(color: .black.opacity(0.25), radius: 14, y: 6)
        .accessibilityHidden(true)
    }

    private func modeCard(_ mode: LockScreenMode, _ symbol: String, _ title: L10n, _ hint: L10n) -> some View {
        let isOn = model.state.lockMode == mode
        return Button { model.state.lockMode = mode } label: {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: symbol).font(.title2)
                    .foregroundStyle(isOn ? AnyShapeStyle(Brand.gradient) : AnyShapeStyle(.secondary))
                Text(model.t(title)).font(.callout.weight(.semibold))
                Text(model.t(hint)).font(.caption).foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.leading)
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 104, alignment: .topLeading)
            .card(cornerRadius: 14, highlighted: isOn)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private var options: some View {
        VStack(alignment: .leading, spacing: 14) {
            Picker(model.t(.lockSource), selection: $model.state.lockWallpaper) {
                Text(model.t(.sameAsDefault)).tag(UUID?.none)
                ForEach(model.state.wallpapers) { Text($0.name).tag(UUID?.some($0.id)) }
            }
            .disabled(model.lockProgress != nil)
            if let source, model.state.lockMode == .still {
                FramePicker(wallpaper: source, seconds: $model.state.lockFrame, showsImage: false).disabled(model.lockProgress != nil)
            }
            if model.state.lockMode == .video {
                if !LockScreenController.supportsVideo { warning(.lockNeeds26) }
                if source?.isWeb == true { warning(.webLockStillOnly) }
            }
            if let progress = model.lockProgress {
                ProgressView(value: progress) { Text(model.t(.preparing)) }
            } else {
                HStack {
                    Button(model.t(.apply)) { Task { await model.applyLockScreen() } }
                        .buttonStyle(.borderedProminent).controlSize(.large).disabled(!canApply)
                    restoreButton
                }
                if model.lockApplied {
                    Label(model.t(.lockApplied), systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private var restoreButton: some View {
        Button(model.t(.restoreSystem)) { Task { await model.restoreSystemWallpaper() } }.controlSize(.large)
    }

    private func warning(_ text: L10n) -> some View {
        Label(model.t(text), systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
    }
}

// MARK: - Settings

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        Form {
            Section {
                HStack(spacing: 14) {
                    Logo(size: 60)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("MotionWall").font(.system(size: 20, weight: .bold, design: .rounded))
                        Text(model.t(.tagline)).foregroundStyle(.secondary)
                        Text("\(model.t(.version)) \(model.updater.version)").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Link(model.t(.sourceCode), destination: URL(string: "https://github.com/Yucheng0208/MotionWall")!)
                }
                UpdateRow(updater: model.updater)
            }
            Section {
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
            } header: {
                header(.general, "gearshape", .gray)
            }
            Section {
                Toggle(model.t(.saveLowPower), isOn: $model.state.power.saveInLowPowerMode)
                Toggle(model.t(.saveOnBattery), isOn: $model.state.power.saveOnBattery)
                Toggle(thresholdTitle, isOn: $model.state.power.saveBelowThreshold)
                if model.state.power.saveBelowThreshold {
                    Slider(value: Binding(get: { Double(model.state.power.batteryThreshold) },
                                          set: { model.state.power.batteryThreshold = Int($0) }), in: 5...95, step: 5)
                }
                Toggle(model.t(.pauseCovered), isOn: $model.state.power.pauseWhenCovered)
            } header: {
                header(.powerSaving, "leaf", .green)
            }
            Section {
                coordinateField(.latitude, value: $model.state.latitude, limit: 90)
                coordinateField(.longitude, value: $model.state.longitude, limit: 180)
                Text(model.t(.locationHint)).font(.caption).foregroundStyle(.secondary)
            } header: {
                header(.location, "sun.max", .orange)
            }
        }
        .formStyle(.grouped)
    }

    private func header(_ title: L10n, _ symbol: String, _ color: Color) -> some View {
        HStack(spacing: 8) {
            SymbolTile(symbol: symbol, color: color, size: 22)
            Text(model.t(title)).font(.headline)
        }
    }

    private var thresholdTitle: String { model.t(.saveBelow) + " \(model.state.power.batteryThreshold)%" }

    private func coordinateField(_ key: L10n, value: Binding<Double?>, limit: Double) -> some View {
        TextField(model.t(key), value: Binding(get: { value.wrappedValue }, set: { new in
            value.wrappedValue = new.map { min(max($0, -limit), limit) }
        }), format: .number)
    }
}

/// Checks for a new version, downloads it, and then offers to restart into it.
private struct UpdateRow: View {
    @EnvironmentObject private var model: AppModel
    @ObservedObject var updater: Updater

    var body: some View {
        HStack(spacing: 12) {
            if isBusy { ProgressView().controlSize(.small) }
            Text(status)
            Spacer()
            if updater.phase == .failed { Link(model.t(.openDownloadPage), destination: Release.page) }
            if case .ready = updater.phase {
                Button(model.t(.restartToUpdate)) { updater.install() }.buttonStyle(.borderedProminent)
            } else {
                Button(model.t(.checkUpdates)) { Task { await updater.check() } }.disabled(isBusy)
            }
        }
        .controlSize(.large)
    }

    private var isBusy: Bool { updater.phase == .checking || updater.phase == .downloading }

    private var status: String {
        switch updater.phase {
        case .idle: return ""
        case .checking: return model.t(.checkingUpdates)
        case .current: return model.t(.upToDate)
        case .downloading: return model.t(.downloadingUpdate)
        case .ready(let version): return model.t(.newVersion) + version
        case .failed: return model.t(.updateFailed)
        }
    }
}
