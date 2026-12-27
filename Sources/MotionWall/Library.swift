import AppKit
import MotionWallCore
import SwiftUI

struct LibraryView: View {
    @EnvironmentObject private var model: AppModel
    @State private var selection: UUID?
    @State private var dropping = false
    @State private var addingPage = false
    @State private var filter: Category?
    @State private var query = ""

    private var shown: [Wallpaper] {
        model.state.wallpapers.filter {
            (filter == nil || $0.category == filter) && (query.isEmpty || $0.name.localizedCaseInsensitiveContains(query))
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if model.state.wallpapers.isEmpty {
                        WelcomeHero(chooseFiles: chooseFiles, addPage: { addingPage = true })
                    } else {
                        if let current = model.current ?? model.state.wallpapers.first {
                            CurrentHero(wallpaper: current) { selection = current.id }
                        }
                        filterBar
                        if shown.isEmpty {
                            Text(model.t(.noResults)).foregroundStyle(.secondary).frame(maxWidth: .infinity).padding(.vertical, 40)
                        } else {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 180, maximum: 300), spacing: 18)], spacing: 18) {
                                ForEach(shown) { wallpaper in
                                    WallpaperCard(wallpaper: wallpaper, isSelected: selection == wallpaper.id) {
                                        selection = selection == wallpaper.id ? nil : wallpaper.id
                                    }
                                }
                            }
                        }
                    }
                    StarterRow()
                    TemplateRow()
                }
                .padding(24)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay {
                if dropping {
                    RoundedRectangle(cornerRadius: 18).fill(Brand.violet.opacity(0.12))
                        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Brand.gradient, style: StrokeStyle(lineWidth: 3, dash: [10, 7])))
                        .overlay(Label(model.t(.dropHint), systemImage: "arrow.down.circle.fill").font(.title2.weight(.semibold))
                            .padding(.horizontal, 22).padding(.vertical, 14).background(.regularMaterial, in: Capsule()))
                        .padding(10)
                        .allowsHitTesting(false)
                }
            }
            .dropDestination(for: URL.self) { urls, _ in
                Task { await model.add(urls) }
                return true
            } isTargeted: { dropping = $0 }

            if let selection, let binding = model.binding(for: selection) {
                Divider()
                WallpaperInspector(wallpaper: binding) { self.selection = nil }.id(selection).frame(width: 290)
            }
        }
        .sheet(isPresented: $addingPage) { AddPageSheet() }
        .toolbar {
            Button { addingPage = true } label: { Label(model.t(.addWeb), systemImage: "globe") }.help(model.t(.addWeb))
            Button { model.newCollage() } label: { Label(model.t(.newCollage), systemImage: "rectangle.3.group") }.help(model.t(.newCollage))
            Button(action: chooseFiles) { Label(model.t(.add), systemImage: "plus") }.help(model.t(.add))
        }
    }

    private var filterBar: some View {
        HStack(spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    chip(nil, title: .all, symbol: "square.grid.2x2")
                    ForEach(Category.allCases.filter { kind in model.state.wallpapers.contains { $0.category == kind } }, id: \.self) {
                        chip($0, title: $0.title, symbol: $0.symbol)
                    }
                }
            }
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField(model.t(.search), text: $query).textFieldStyle(.plain)
            }
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(.primary.opacity(0.06), in: Capsule())
            .frame(width: 170)
        }
    }

    private func chip(_ kind: Category?, title: L10n, symbol: String) -> some View {
        let isOn = filter == kind
        return Button { filter = kind } label: {
            Label(model.t(title), systemImage: symbol).font(.callout.weight(.medium)).fixedSize()
                .padding(.horizontal, 12).padding(.vertical, 6)
                .foregroundStyle(isOn ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                .background(isOn ? AnyShapeStyle(Brand.gradient) : AnyShapeStyle(.primary.opacity(0.06)), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func chooseFiles() {
        let urls = model.chooseFiles()
        Task { await model.add(urls) }
    }
}

/// First run: what the app does and three ways to begin.
private struct WelcomeHero: View {
    @EnvironmentObject private var model: AppModel
    let chooseFiles: () -> Void
    let addPage: () -> Void

    var body: some View {
        VStack(spacing: 22) {
            Logo(size: 92)
            VStack(spacing: 8) {
                Text(model.t(.heroTitle)).font(.system(size: 32, weight: .bold, design: .rounded))
                Text(model.t(.heroHint)).font(.title3).opacity(0.85)
            }
            .multilineTextAlignment(.center)
            HStack(spacing: 14) {
                action("photo.badge.plus", .chooseFile, .fileCardHint, chooseFiles)
                action("globe", .addWeb, .webCardHint, addPage)
                action("rectangle.3.group", .newCollage, .collageCardHint) { model.newCollage() }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 24).padding(.vertical, 34)
        .frame(maxWidth: .infinity)
        .background { StarterPreview(starter: .aurora, isPlaying: model.previewDecision == .play) }
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func action(_ symbol: String, _ title: L10n, _ hint: L10n, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            VStack(spacing: 7) {
                Image(systemName: symbol).font(.system(size: 24, weight: .medium)).frame(height: 30)
                Text(model.t(title)).font(.headline)
                Text(model.t(hint)).font(.caption).opacity(0.8).multilineTextAlignment(.center)
            }
            .padding(14)
            .frame(maxWidth: 190, minHeight: 112)
            .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(.white.opacity(0.25)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// The wallpaper on the main display, playing.
private struct CurrentHero: View {
    @EnvironmentObject private var model: AppModel
    let wallpaper: Wallpaper
    let showDetails: () -> Void

    var body: some View {
        let isActive = model.isActive(wallpaper.id)
        WallpaperPreview(wallpaper: wallpaper, decision: model.previewDecision, coordinate: model.coordinate)
            .frame(height: 250)
            .overlay(LinearGradient(colors: [.clear, .black.opacity(0.72)], startPoint: .center, endPoint: .bottom).allowsHitTesting(false))
            .overlay(alignment: .bottomLeading) {
                HStack(alignment: .bottom, spacing: 10) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(model.t(!isActive ? .noWallpaper : model.paused ? .pausedState : .nowPlaying))
                            .font(.caption.weight(.semibold)).opacity(0.85)
                        Text(wallpaper.name).font(.system(size: 24, weight: .bold, design: .rounded)).lineLimit(1)
                    }
                    Spacer(minLength: 12)
                    if isActive {
                        round(model.paused ? "play.fill" : "pause.fill", model.paused ? .resumeAll : .pauseAll) { model.paused.toggle() }
                    } else {
                        Button(model.t(.useOnAll)) { model.setEverywhere(wallpaper.id) }.buttonStyle(.borderedProminent).controlSize(.large)
                    }
                    round("slider.horizontal.3", .details, showDetails)
                }
                .foregroundStyle(.white)
                .padding(20)
            }
            .overlay(alignment: .topLeading) { KindBadge(wallpaper: wallpaper).padding(14) }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: .black.opacity(0.2), radius: 12, y: 5)
    }

    private func round(_ symbol: String, _ title: L10n, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            Image(systemName: symbol).font(.system(size: 15, weight: .bold)).frame(width: 38, height: 38)
                .background(.white.opacity(0.22), in: Circle()).contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(model.t(title))
        .accessibilityLabel(model.t(title))
    }
}

private struct WallpaperCard: View {
    @EnvironmentObject private var model: AppModel
    let wallpaper: Wallpaper
    let isSelected: Bool
    let select: () -> Void
    @State private var hovering = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            FrameImage(wallpaper: wallpaper, cornerRadius: 0)
                .overlay {
                    // Plays under the pointer.
                    if hovering && !wallpaper.isWeb {
                        WallpaperPreview(wallpaper: wallpaper, coordinate: model.coordinate).allowsHitTesting(false)
                    }
                }
                .overlay(alignment: .topLeading) { KindBadge(wallpaper: wallpaper).padding(8) }
                .overlay(alignment: .bottomTrailing) {
                    if hovering && !model.isActive(wallpaper.id) {
                        Button(model.t(.useOnAll)) { model.setEverywhere(wallpaper.id) }
                            .buttonStyle(.borderedProminent).controlSize(.small).padding(8)
                    }
                }
            HStack(spacing: 6) {
                Text(wallpaper.name).font(.callout.weight(.medium)).lineLimit(1).truncationMode(.middle)
                Spacer(minLength: 0)
                if model.isActive(wallpaper.id) {
                    Label(model.t(.active), systemImage: "checkmark.circle.fill").font(.caption.weight(.semibold))
                        .foregroundStyle(Brand.violet).fixedSize()
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 10)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .card(highlighted: isSelected)
        .hoverLift(hovering)
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .onTapGesture(perform: select)
        .contextMenu {
            Button(model.t(.useOnAll)) { model.setEverywhere(wallpaper.id) }
            if case .collage = wallpaper.source { Button(model.t(.edit)) { model.edit(wallpaper) } }
            Button(model.t(.delete), role: .destructive) { model.state.remove(wallpaper.id) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default, select)
        .accessibilityAction(named: Text(model.t(.useOnAll))) { model.setEverywhere(wallpaper.id) }
    }
}

private struct StarterRow: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(model.t(.starters)).font(.title3.weight(.bold))
                Text(model.t(.startersHint)).font(.callout).foregroundStyle(.secondary)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140, maximum: 300), spacing: 14)], spacing: 14) {
                ForEach(Starter.allCases) { StarterCard(starter: $0) }
            }
        }
    }
}

private struct TemplateRow: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(model.t(.templateTitle)).font(.title3.weight(.bold))
                Text(model.t(.templateHint)).font(.callout).foregroundStyle(.secondary)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140, maximum: 300), spacing: 14)], spacing: 14) {
                ForEach(CollageTemplate.allCases) { template in
                    TemplateCard(template: template) { model.startCollage(from: template) }
                }
            }
        }
    }
}

private struct StarterCard: View {
    @EnvironmentObject private var model: AppModel
    let starter: Starter
    @State private var hovering = false

    var body: some View {
        Button { Task { await model.use(starter) } } label: {
            StarterPreview(starter: starter, isPlaying: hovering)
                .aspectRatio(16.0 / 10, contentMode: .fit)
                .overlay(alignment: .bottomLeading) {
                    Text(model.t(starter.title)).font(.callout.weight(.bold)).foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.5), radius: 3).padding(10)
                }
                .overlay {
                    if let making = model.making, making.starter == starter {
                        ZStack {
                            Color.black.opacity(0.55)
                            VStack(spacing: 8) {
                                ProgressView(value: making.progress).frame(width: 90)
                                Text(model.t(.making)).font(.caption)
                            }
                            .foregroundStyle(.white)
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .hoverLift(hovering)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(model.making != nil)
        .onHover { hovering = $0 }
    }
}
