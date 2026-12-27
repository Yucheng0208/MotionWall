import Foundation

public enum SystemWallpaperError: Error, Equatable {
    /// The user has to pick an Apple aerial / wallpaper in System Settings once.
    case notPrepared
    case malformed(String)
    /// macOS rewrote the file while it was being edited.
    case changedDuringEdit
}

/// Edits the per-user wallpaper files so a custom video becomes a system aerial, which
/// macOS then plays on the Lock Screen. Apple does not document these formats, so every edit
/// is limited to our own keys, backed up first, and refused when the layout is unfamiliar.
public struct SystemWallpaper {
    public static let categoryID = "6D6F7469-6F6E-4000-8000-57414C4C0001"
    static let subcategoryID = "6D6F7469-6F6E-4000-8000-57414C4C0002"
    static let provider = "com.apple.wallpaper.choice.aerials"

    public let root: URL
    public let backups: URL

    /// macOS 27: Apple's catalogue, which can only be read. Ours is then a separate, extended
    /// copy that the caller points macOS to. Nil on macOS 26, where the shared file is edited.
    public let template: URL?

    public init(root: URL, backups: URL, template: URL? = nil) {
        self.root = root
        self.backups = backups
        self.template = template
    }

    public var manifest: URL {
        root.appendingPathComponent(template == nil ? "aerials/manifest/entries.json" : "aerials/motionwall/entries.json")
    }
    public var selection: URL { root.appendingPathComponent("Store/Index.plist") }
    public func video(_ id: String) -> URL { root.appendingPathComponent("aerials/videos/\(id).mov") }
    public func thumbnail(_ id: String) -> URL { root.appendingPathComponent("aerials/thumbnails/\(id).png") }
    var savedSelection: URL { backups.appendingPathComponent("Index-before-MotionWall.plist") }

    /// Throws unless both files exist in the layout we know. Call before the slow video export.
    public func check() throws {
        _ = try addingAsset(id: UUID().uuidString, title: "", to: read(template ?? manifest))
        _ = try selecting(id: UUID().uuidString, now: Date(), in: read(selection))
    }

    /// Registers a video already placed at `video(id)` and selects it. Replaces any earlier one.
    public func install(id: String, title: String, now: Date = Date()) throws {
        let oldManifest = try read(template ?? manifest)
        let oldSelection = try read(selection)
        let newManifest = try addingAsset(id: id, title: title, to: oldManifest)
        let newSelection = try selecting(id: id, now: now, in: oldSelection)
        let ownCopy = template == nil ? oldManifest : try? read(manifest)
        let previous = try ownCopy.map(ownAssetIDs) ?? []

        try FileManager.default.createDirectory(at: backups, withIntermediateDirectories: true)
        if template == nil {
            try oldManifest.write(to: backups.appendingPathComponent("entries-latest.json"), options: .atomic)
        }
        // Keep the user's own selection, not one that already points at an earlier video of ours.
        if !FileManager.default.fileExists(atPath: savedSelection.path) {
            try oldSelection.write(to: savedSelection, options: .atomic)
        }

        if template == nil {
            try replace(manifest, old: oldManifest, new: newManifest)
        } else {
            try writeOwnCopy(newManifest)
        }
        do {
            try replace(selection, old: oldSelection, new: newSelection)
        } catch {
            if let ownCopy {
                try? ownCopy.write(to: manifest, options: .atomic)
            } else {
                try? FileManager.default.removeItem(at: manifest)
            }
            throw error
        }
        for old in previous where old != id { deleteFiles(old) }
    }

    /// Brings back the selection saved by the first `install` and removes our entries and videos.
    public func uninstall() throws {
        if FileManager.default.fileExists(atPath: savedSelection.path) {
            try read(savedSelection).write(to: selection, options: .atomic)
            try FileManager.default.removeItem(at: savedSelection)
        }
        guard let data = try? read(manifest) else { return }
        let ids = try ownAssetIDs(in: data)
        if template != nil {
            try FileManager.default.removeItem(at: manifest)
            ids.forEach(deleteFiles)
            return
        }
        try replace(manifest, old: data, new: removingOwnEntries(from: data))
        ids.forEach(deleteFiles)
    }

    /// Puts our catalogue entry back after macOS refreshed the catalogue, but only while the
    /// video is still the selected wallpaper. Returns whether anything changed.
    public func repair(id: String, title: String) throws -> Bool {
        guard FileManager.default.fileExists(atPath: video(id).path),
              let all = try plist(read(selection))["AllSpacesAndDisplays"] as? [String: Any],
              Self.assetID(in: all) == id else { return false }
        if let template {
            // Follows Apple's own changes to the catalogue after a macOS update.
            let new = try addingAsset(id: id, title: title, to: read(template))
            guard (try? read(manifest)) != new else { return false }
            try writeOwnCopy(new)
            return true
        }
        let old = try read(manifest)
        guard try !ownAssetIDs(in: old).contains(id) else { return false }
        try replace(manifest, old: old, new: addingAsset(id: id, title: title, to: old))
        return true
    }

    /// False once macOS has refreshed its catalogue or the user picked another wallpaper.
    public func isInstalled(id: String) -> Bool {
        guard let m = try? read(manifest), let ids = try? ownAssetIDs(in: m), ids.contains(id),
              let s = try? plist(read(selection)),
              let all = s["AllSpacesAndDisplays"] as? [String: Any] else { return false }
        return Self.assetID(in: all) == id
    }

    // MARK: Aerial catalogue

    func addingAsset(id: String, title: String, to data: Data) throws -> Data {
        var json = try object(removingOwnEntries(from: data))
        guard var assets = json["assets"] as? [[String: Any]],
              var categories = json["categories"] as? [[String: Any]] else {
            throw SystemWallpaperError.malformed("entries.json")
        }
        let preview = thumbnail(id).absoluteString
        let shot = "MOTIONWALL_" + id.replacingOccurrences(of: "-", with: "_")
        assets.append([
            "id": id, "shotID": shot, "localizedNameKey": title, "accessibilityLabel": title,
            "includeInShuffle": false, "showInTopLevel": true, "preferredOrder": 0,
            "categories": [Self.categoryID], "subcategories": [Self.subcategoryID],
            "pointsOfInterest": ["0": shot + "_0"],
            "previewImage": preview, "url-4K-SDR-240FPS": video(id).absoluteString,
        ])
        func group(_ id: String, asset: String) -> [String: Any] {
            ["id": id, "localizedNameKey": "MotionWall", "localizedDescriptionKey": "MotionWall",
             "preferredOrder": 0, "previewImage": preview, "representativeAssetID": asset]
        }
        var category = group(Self.categoryID, asset: id)
        category["subcategories"] = [group(Self.subcategoryID, asset: id)]
        categories.append(category)
        json["assets"] = assets
        json["categories"] = categories
        return try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys])
    }

    func removingOwnEntries(from data: Data) throws -> Data {
        var json = try object(data)
        guard let assets = json["assets"] as? [[String: Any]],
              let categories = json["categories"] as? [[String: Any]] else {
            throw SystemWallpaperError.malformed("entries.json")
        }
        json["assets"] = assets.filter { !Self.isOwn($0) }
        json["categories"] = categories.filter { $0["id"] as? String != Self.categoryID }
        return try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys])
    }

    func ownAssetIDs(in data: Data) throws -> [String] {
        (try object(data)["assets"] as? [[String: Any]] ?? [])
            .filter(Self.isOwn).compactMap { $0["id"] as? String }
            .filter { UUID(uuidString: $0) != nil } // These become file names to delete.
    }

    private static func isOwn(_ asset: [String: Any]) -> Bool {
        (asset["categories"] as? [String])?.contains(categoryID) ?? false
    }

    // MARK: Selection store

    func selecting(id: String, now: Date, in data: Data) throws -> Data {
        var store = try plist(data)
        guard var spaces = store["Spaces"] as? [String: Any] else {
            throw SystemWallpaperError.malformed("Index.plist")
        }
        guard let fallback = store["SystemDefault"] as? [String: Any] else {
            throw SystemWallpaperError.malformed("Index.plist")
        }
        // Type "idle" means a screen saver alone: each display or Space then has its own
        // wallpaper, which would win over the shared one. `uninstall` brings those back.
        var all = store["AllSpacesAndDisplays"] as? [String: Any] ?? [:]
        let perDisplay = all["Type"] as? String != "linked" && all["Type"] as? String != "individual"
        if perDisplay {
            all = [:]
            store["Displays"] = [String: Any]()
        }
        let configuration = try binaryPlist(["assetID": id])
        let options = try binaryPlist(["values": [String: Any]()])
        let choice: [String: Any] = [
            "Configuration": configuration, "Files": [Any](), "Provider": Self.provider,
        ]
        let content: [String: Any] = ["Choices": [choice], "EncodedOptionValues": options, "Shuffle": "$null"]
        let linked: [String: Any] = ["Content": content, "LastSet": now, "LastUse": now]
        func link(_ scope: [String: Any]) -> [String: Any] {
            var scope = scope
            scope["Type"] = "linked"
            scope["Linked"] = linked
            return scope
        }
        store["AllSpacesAndDisplays"] = link(all)
        store["SystemDefault"] = link(fallback)
        for (key, value) in spaces {
            guard var space = value as? [String: Any] else { continue }
            if perDisplay { space["Displays"] = [String: Any]() }
            if let scope = space["Default"] as? [String: Any] { space["Default"] = link(scope) }
            spaces[key] = space
        }
        store["Spaces"] = spaces
        return try binaryPlist(store)
    }

    static func assetID(in scope: [String: Any]) -> String? {
        guard scope["Type"] as? String == "linked",
              let linked = scope["Linked"] as? [String: Any],
              let content = linked["Content"] as? [String: Any],
              let choice = (content["Choices"] as? [[String: Any]])?.first,
              let data = choice["Configuration"] as? Data,
              let config = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any]
        else { return nil }
        return config["assetID"] as? String
    }

    // MARK: Files

    private func read(_ url: URL) throws -> Data {
        guard FileManager.default.fileExists(atPath: url.path) else { throw SystemWallpaperError.notPrepared }
        return try Data(contentsOf: url)
    }

    private func replace(_ url: URL, old: Data, new: Data) throws {
        guard try read(url) == old else { throw SystemWallpaperError.changedDuringEdit }
        try new.write(to: url, options: .atomic)
    }

    private func writeOwnCopy(_ data: Data) throws {
        try FileManager.default.createDirectory(at: manifest.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: manifest, options: .atomic)
    }

    private func deleteFiles(_ id: String) {
        try? FileManager.default.removeItem(at: video(id))
        try? FileManager.default.removeItem(at: thumbnail(id))
    }

    private func object(_ data: Data) throws -> [String: Any] {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw SystemWallpaperError.malformed("entries.json")
        }
        return json
    }

    private func plist(_ data: Data) throws -> [String: Any] {
        guard let value = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any] else {
            throw SystemWallpaperError.malformed("Index.plist")
        }
        return value
    }

    private func binaryPlist(_ value: [String: Any]) throws -> Data {
        try PropertyListSerialization.data(fromPropertyList: value, format: .binary, options: 0)
    }
}
