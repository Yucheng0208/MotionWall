import AppKit
import MotionWallCore
import SwiftUI

struct CollageEditor: View {
    @EnvironmentObject private var model: AppModel
    @State private var selection: UUID?
    @State private var aspect = 16.0 / 10
    @State private var dragStart: UnitRect?

    private struct Shape: Identifiable {
        let id: String
        let aspect: Double
    }
    private static let shapes = [
        Shape(id: "16:10", aspect: 16.0 / 10), Shape(id: "16:9", aspect: 16.0 / 9), Shape(id: "21:9", aspect: 21.0 / 9),
        Shape(id: "32:9", aspect: 32.0 / 9), Shape(id: "4:3", aspect: 4.0 / 3), Shape(id: "9:16", aspect: 9.0 / 16),
    ]

    private var collage: Collage {
        get {
            if case .collage(let collage) = model.draft.source { return collage }
            return Collage()
        }
        nonmutating set { model.draft.source = .collage(newValue) }
    }

    private var selectedIndex: Int? { collage.cells.firstIndex { $0.id == selection } }

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 12) {
                GeometryReader { proxy in
                    let size = Geometry.contentRect(content: CGSize(width: aspect * 100, height: 100),
                                                    container: proxy.size, scaling: .fit).size
                    if collage.cells.isEmpty && model.slots.isEmpty {
                        picker.frame(width: proxy.size.width, height: proxy.size.height)
                    } else {
                        canvas(size).position(x: proxy.size.width / 2, y: proxy.size.height / 2)
                    }
                }
                Text(model.t(.collageHint)).font(.caption).foregroundStyle(.secondary)
            }
            .padding(20)
            Divider()
            controls.frame(width: 270)
        }
        .onAppear { if model.draft.name.isEmpty { model.newCollage() } }
        .toolbar {
            Button { model.newCollage(); selection = nil } label: { Label(model.t(.newCollage), systemImage: "doc.badge.plus") }
            Button(model.t(.save)) { model.saveDraft(apply: false) }.disabled(collage.cells.isEmpty)
            Button(model.t(.useOnAll)) { model.saveDraft(apply: true) }.disabled(collage.cells.isEmpty)
        }
    }

    /// Shown for a new collage: start from a template or from nothing.
    private var picker: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 4) {
                    Text(model.t(.templateTitle)).font(.title2.weight(.bold))
                    Text(model.t(.templateHint)).foregroundStyle(.secondary)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 120, maximum: 220), spacing: 14)], spacing: 14) {
                    ForEach(CollageTemplate.allCases) { template in
                        TemplateCard(template: template) { model.startCollage(from: template) }
                    }
                }
                Button { chooseMedia() } label: { Label(model.t(.emptyCollage), systemImage: "plus") }.controlSize(.large)
            }
            .padding(8)
        }
        .dropDestination(for: URL.self) { urls, _ in
            Task { await addMedia(urls) }
            return true
        }
    }

    // MARK: Canvas

    private func canvas(_ size: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            WallpaperPreview(wallpaper: model.draft, decision: model.previewDecision, coordinate: model.coordinate)
            Color.clear.contentShape(Rectangle()).onTapGesture { selection = nil }
            ForEach(model.slots) { place($0, in: size) }
            ForEach(collage.cells) { handle($0, in: size) }
        }
        .frame(width: size.width, height: size.height)
        .coordinateSpace(name: "canvas")
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .shadow(color: .black.opacity(0.25), radius: 12, y: 5)
        .dropDestination(for: URL.self) { urls, _ in
            Task { await addMedia(urls) }
            return true
        }
    }

    /// An empty template place: click it to choose a file, or drop one on it.
    private func place(_ slot: TemplateSlot, in size: CGSize) -> some View {
        let rect = Geometry.rect(slot.frame, in: size)
        let shape = RoundedRectangle(cornerRadius: min(rect.width, rect.height) * slot.cornerRadius, style: .continuous)
        return Button { chooseMedia(for: slot.id) } label: {
            shape.fill(Brand.violet.opacity(0.30))
                .overlay(shape.strokeBorder(.white.opacity(0.8), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])))
                .overlay {
                    VStack(spacing: 5) {
                        Image(systemName: "plus.circle.fill").font(.title2)
                        if rect.width > 90, rect.height > 60 { Text(model.t(.fillSlot)).font(.caption.weight(.semibold)) }
                    }
                    .foregroundStyle(.white).shadow(color: .black.opacity(0.4), radius: 3)
                }
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(model.t(.fillSlot))
        .frame(width: rect.width, height: rect.height)
        .dropDestination(for: URL.self) { urls, _ in
            Task { await addMedia(urls, startingAt: slot.id) }
            return true
        }
        .rotationEffect(.degrees(slot.rotation))
        .position(x: rect.midX, y: rect.midY)
    }

    private func handle(_ cell: CollageCell, in size: CGSize) -> some View {
        let rect = Geometry.rect(cell.frame, in: size)
        let selected = selection == cell.id
        return Rectangle()
            .fill(Color.white.opacity(0.001))
            .overlay { if selected { Rectangle().strokeBorder(Color.accentColor, lineWidth: 2) } }
            .overlay(alignment: .bottomTrailing) {
                if selected {
                    Circle().fill(Color.accentColor).overlay(Circle().strokeBorder(.white, lineWidth: 2))
                        .frame(width: 18, height: 18)
                        .gesture(drag(cell, size: size) { start, dx, dy in
                            // Undo the cell's rotation so the edges follow the pointer.
                            let a = cell.rotation * .pi / 180
                            let w = Double(size.width), h = Double(size.height)
                            let x: Double = dx * w, y: Double = dy * h
                            var next = start
                            next.width += (x * cos(a) + y * sin(a)) / w
                            next.height += (y * cos(a) - x * sin(a)) / h
                            next.width = min(next.width, 1 - start.x)
                            next.height = min(next.height, 1 - start.y)
                            return next
                        })
                }
            }
            .frame(width: rect.width, height: rect.height)
            .rotationEffect(.degrees(cell.rotation))
            .position(x: rect.midX, y: rect.midY)
            .gesture(drag(cell, size: size) { start, dx, dy in
                var next = start
                next.x += dx
                next.y += dy
                return next
            })
            .onTapGesture { selection = cell.id }
    }

    private func drag(_ cell: CollageCell, size: CGSize,
                      change: @escaping (UnitRect, Double, Double) -> UnitRect) -> some Gesture {
        DragGesture(minimumDistance: 2, coordinateSpace: .named("canvas"))
            .onChanged { value in
                selection = cell.id
                let start = dragStart ?? cell.frame
                dragStart = start
                guard let index = collage.cells.firstIndex(where: { $0.id == cell.id }), size.width > 0, size.height > 0 else { return }
                collage.cells[index].frame = Geometry.clamp(change(start, Double(value.translation.width / size.width),
                                                                   Double(value.translation.height / size.height)))
            }
            .onEnded { _ in dragStart = nil }
    }

    // MARK: Controls

    private var controls: some View {
        Form {
            Section {
                TextField(model.t(.rename), text: $model.draft.name)
                Button(model.t(.addMedia)) { chooseMedia() }
                Menu(model.t(.templates)) {
                    let count = collage.cells.count
                    ForEach(CollageTemplate.allCases) { template in
                        Button(model.t(template.title)) { model.use(template) }
                    }
                    Divider()
                    Group {
                        Button(model.t(.autoGrid)) { arrange(Geometry.autoRows(count: count, aspect: aspect)) }
                        Button(model.t(.spaced)) { arrange(Geometry.autoRows(count: count, aspect: aspect), gap: 0.02) }
                        Button(model.t(.sideBySide)) { arrange([count]) }
                        Button(model.t(.stacked)) { arrange(Array(repeating: 1, count: count)) }
                        Button(model.t(.onePlusTwo)) { arrange([1, max(count - 1, 0)]) }
                    }
                    .disabled(collage.cells.isEmpty)
                }
                Picker(model.t(.previewShape), selection: $aspect) {
                    ForEach(Self.shapes) { Text($0.id).tag($0.aspect) }
                }
                ColorPicker(model.t(.background), selection: Binding {
                    Color(.sRGB, red: collage.background.red, green: collage.background.green, blue: collage.background.blue)
                } set: { color in
                    guard let c = NSColor(color).usingColorSpace(.sRGB) else { return }
                    collage.background = RGB(red: c.redComponent, green: c.greenComponent, blue: c.blueComponent)
                }, supportsOpacity: false)
            }
            if let index = selectedIndex {
                Section {
                    ScalingPicker(scaling: cellBinding(index, \.scaling))
                    LabeledContent(model.t(.rotation)) { Slider(value: cellBinding(index, \.rotation), in: -180...180) }
                    LabeledContent(model.t(.corners)) { Slider(value: cellBinding(index, \.cornerRadius), in: 0...0.5) }
                    Button(model.t(.toFront)) { move(index, toFront: true) }
                    Button(model.t(.toBack)) { move(index, toFront: false) }
                    Button(model.t(.delete), role: .destructive) {
                        collage.cells.remove(at: index)
                        selection = nil
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    /// Looks the cell up by id, because a control can fire once more after its cell is deleted.
    private func cellBinding<Value>(_ index: Int, _ key: WritableKeyPath<CollageCell, Value>) -> Binding<Value> {
        let cell = collage.cells[index]
        return Binding {
            (collage.cells.first { $0.id == cell.id } ?? cell)[keyPath: key]
        } set: { value in
            if let i = collage.cells.firstIndex(where: { $0.id == cell.id }) { collage.cells[i][keyPath: key] = value }
        }
    }

    private func move(_ index: Int, toFront: Bool) {
        var cells = collage.cells
        let cell = cells.remove(at: index)
        cells.insert(cell, at: toFront ? cells.count : 0)
        collage.cells = cells
    }

    private func arrange(_ rows: [Int], gap: Double = 0) {
        var next = collage
        for (index, frame) in Geometry.grid(rows: rows, gap: gap).enumerated() where next.cells.indices.contains(index) {
            next.cells[index].frame = frame
            next.cells[index].rotation = 0
        }
        collage = next
        model.dropEmptySlots()
    }

    private func chooseMedia(for slot: UUID? = nil) {
        let urls = model.chooseFiles()
        Task { await addMedia(urls, startingAt: slot) }
    }

    private func addMedia(_ urls: [URL], startingAt slot: UUID? = nil) async {
        let draftID = model.draft.id
        var slot = slot
        for url in urls {
            // The user may have opened another collage while a large file was being read.
            guard let file = await model.importFile(url), model.draft.id == draftID else { continue }
            if let filled = model.fill(slot, with: file) {
                selection = filled
                slot = nil
                continue
            }
            let offset = Double(collage.cells.count % 6) * 0.06
            let cell = CollageCell(media: file, frame: Geometry.clamp(UnitRect(x: 0.05 + offset, y: 0.05 + offset, width: 0.45, height: 0.45)))
            collage.cells.append(cell)
            selection = cell.id
        }
    }
}
