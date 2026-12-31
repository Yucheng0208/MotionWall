#if canImport(CoreGraphics)
import CoreGraphics
#endif
import XCTest
@testable import MotionWallCore

final class CoreTests: XCTestCase {
    let displays = [CGSize(width: 1512, height: 982), CGSize(width: 3840, height: 2160),
                    CGSize(width: 5120, height: 1440), CGSize(width: 1080, height: 1920)]

    func testScalingOnEveryDisplayShape() {
        for d in displays {
            for c in [CGSize(width: 1920, height: 1080), CGSize(width: 500, height: 900)] {
                let fill = Geometry.contentRect(content: c, container: d, scaling: .fill)
                XCTAssertGreaterThanOrEqual(fill.width, d.width - 0.01)
                XCTAssertGreaterThanOrEqual(fill.height, d.height - 0.01)
                XCTAssertEqual(fill.width / fill.height, c.width / c.height, accuracy: 0.001)
                let fit = Geometry.contentRect(content: c, container: d, scaling: .fit)
                XCTAssertLessThanOrEqual(fit.width, d.width + 0.01)
                XCTAssertLessThanOrEqual(fit.height, d.height + 0.01)
                XCTAssertEqual(fit.midX, d.width / 2, accuracy: 0.01)
                XCTAssertEqual(Geometry.contentRect(content: c, container: d, scaling: .stretch).size, d)
                XCTAssertEqual(Geometry.contentRect(content: c, container: d, scaling: .center).size, c)
            }
        }
    }

    func testWindowFrameIsRepaired() {
        let visible = CGRect(x: 0, y: 50, width: 1440, height: 800)
        let minimum = CGSize(width: 760, height: 500)
        // Left behind on a display that was unplugged.
        XCTAssertTrue(visible.contains(Geometry.windowFrame(CGRect(x: 5000, y: -900, width: 900, height: 600), visible: visible, minimum: minimum)))
        XCTAssertEqual(Geometry.windowFrame(CGRect(x: 0, y: 50, width: 9000, height: 9000), visible: visible, minimum: minimum), visible)
        XCTAssertEqual(Geometry.windowFrame(CGRect(x: 100, y: 100, width: 10, height: 10), visible: visible, minimum: minimum).size, minimum)
        let good = CGRect(x: 100, y: 100, width: 900, height: 600)
        XCTAssertEqual(Geometry.windowFrame(good, visible: visible, minimum: minimum), good)
        let tiny = CGRect(x: 0, y: 0, width: 640, height: 400)
        XCTAssertEqual(Geometry.windowFrame(good, visible: tiny, minimum: minimum), tiny)
        XCTAssertTrue(visible.contains(Geometry.windowFrame(CGRect(x: CGFloat.nan, y: 0, width: .infinity, height: 1), visible: visible, minimum: minimum)))
    }

    func testCollageGeometry() {
        for count in 1...9 {
            for aspect in [0.56, 1.6, 3.5] {
                let rows = Geometry.autoRows(count: count, aspect: aspect)
                XCTAssertEqual(rows.reduce(0, +), count)
                for gap in [0, 0.02] {
                    for r in Geometry.grid(rows: rows, gap: gap) {
                        XCTAssertGreaterThan(r.width, 0)
                        XCTAssertLessThanOrEqual(r.x + r.width, 1.0001)
                        XCTAssertLessThanOrEqual(r.y + r.height, 1.0001)
                    }
                }
            }
        }
        let c = Geometry.clamp(UnitRect(x: 2, y: -1, width: 0, height: 5))
        XCTAssertEqual(c, UnitRect(x: 1 - Geometry.minimumCellSide, y: 0, width: Geometry.minimumCellSide, height: 1))
    }

    func testEncodeSizeIsEvenAndCapped() {
        XCTAssertEqual(Geometry.encodeSize(CGSize(width: 5120, height: 2880)), CGSize(width: 3840, height: 2160))
        let s = Geometry.encodeSize(CGSize(width: 3025, height: 1965))
        XCTAssertEqual(s.width.truncatingRemainder(dividingBy: 2), 0)
        XCTAssertEqual(s.height.truncatingRemainder(dividingBy: 2), 0)
    }

    func testPowerPolicy() {
        var s = PowerSettings()
        var c = PowerConditions()
        XCTAssertEqual(PowerPolicy.decide(c, covered: false, settings: s), .play)
        XCTAssertEqual(PowerPolicy.decide(c, covered: true, settings: s), .pause)
        c.batteryPercent = 10 // Low but charging.
        XCTAssertEqual(PowerPolicy.decide(c, covered: false, settings: s), .play)
        c.onBattery = true
        XCTAssertEqual(PowerPolicy.decide(c, covered: false, settings: s), .powerSave)
        c.batteryPercent = 80
        XCTAssertEqual(PowerPolicy.decide(c, covered: false, settings: s), .play)
        s.saveOnBattery = true
        XCTAssertEqual(PowerPolicy.decide(c, covered: false, settings: s), .powerSave)
        c = PowerConditions()
        c.lowPowerMode = true
        XCTAssertEqual(PowerPolicy.decide(c, covered: true, settings: s), .powerSave)
        c = PowerConditions()
        c.inactive = true
        XCTAssertEqual(PowerPolicy.decide(c, covered: false, settings: s), .pause)
    }

    func encode(_ v: [String: Any]) throws -> String {
        try PropertyListSerialization.data(fromPropertyList: v, format: .binary, options: 0).base64EncodedString()
    }

    func testHEICSchedules() throws {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        func at(_ hour: Int) -> Date { utc.date(from: DateComponents(year: 2026, month: 3, day: 20, hour: hour))! }

        let time = try XCTUnwrap(HEICSchedule(tag: "h24", base64: encode(["ti": [["t": 0.75, "i": 2], ["t": 0.25, "i": 0], ["t": 0.5, "i": 1]]])))
        func index(_ s: HEICSchedule, _ hour: Int, dark: Bool = false) -> Int {
            s.imageIndex(date: at(hour), calendar: utc, latitude: 0, longitude: 0, isDark: dark)
        }
        XCTAssertEqual([1, 7, 13, 20].map { index(time, $0) }, [2, 0, 1, 2])

        let look = try XCTUnwrap(HEICSchedule(tag: "apr", base64: encode(["l": 0, "d": 1])))
        XCTAssertEqual(index(look, 1), 0)
        XCTAssertEqual(index(look, 1, dark: true), 1)

        let solar = try XCTUnwrap(HEICSchedule(tag: "solar", base64: encode(["si": [
            ["a": 85.0, "z": 180.0, "i": 0], ["a": -70.0, "z": 0.0, "i": 1], ["a": 5.0, "z": 90.0, "i": 2], ["a": 5.0, "z": 270.0, "i": 3]]])))
        XCTAssertEqual([12, 0, 6, 18].map { index(solar, $0) }, [0, 1, 2, 3])
        XCTAssertNil(HEICSchedule(tag: "solar", base64: "not a plist"))
        XCTAssertNil(HEICSchedule(tag: "apr", base64: try encode(["l": -1, "d": 1])))
    }

    func testSunInTaipei() {
        // Summer solstice, local solar noon is close to 11:56 (UTC+8); expected altitude 90 - (25.03 - 23.44).
        let date = ISO8601DateFormatter().date(from: "2026-06-21T03:56:00Z")!
        XCTAssertEqual(Sun.position(date: date, latitude: 25.03, longitude: 121.56).altitude, 88.4, accuracy: 1)
    }

    func testWebAddresses() throws {
        XCTAssertEqual(WebAddress.parse(" example.com/a?b=1 ")?.absoluteString, "https://example.com/a?b=1")
        XCTAssertEqual(WebAddress.parse("http://localhost:3000")?.absoluteString, "http://localhost:3000")
        XCTAssertEqual(WebAddress.parse("localhost:3000")?.absoluteString, "https://localhost:3000")
        for bad in ["", "   ", "two words", "javascript://x", "file:///etc/hosts", "https://"] {
            XCTAssertNil(WebAddress.parse(bad), bad)
        }
        XCTAssertTrue(WebAddress.isPage(URL(fileURLWithPath: "/a/index.HTML")))
        var page = MediaFile.web(URL(string: "https://example.com")!)
        page.pageAppearance = .dark
        var state = AppState()
        state.wallpapers = [Wallpaper(name: "w", source: .media(page))]
        XCTAssertEqual(try JSONDecoder().decode(AppState.self, from: JSONEncoder().encode(state)), state)
        XCTAssertEqual(state.referencedFiles, [])
        // Libraries saved before web pages existed.
        XCTAssertEqual(try JSONDecoder().decode(MediaFile.self, from: Data(#"{"kind":"image","fileName":"p.jpg"}"#.utf8)),
                       MediaFile(kind: .image, fileName: "p.jpg"))
    }

    func testTemplates() {
        for template in CollageTemplate.allCases {
            XCTAssertGreaterThan(template.slots.count, 1)
            for slot in template.slots { // Nothing may start outside the canvas or too small to grab.
                let clamped = Geometry.clamp(slot.frame)
                XCTAssertEqual(slot.frame.x, clamped.x, accuracy: 1e-9)
                XCTAssertEqual(slot.frame.y, clamped.y, accuracy: 1e-9)
                XCTAssertEqual(slot.frame.width, clamped.width, accuracy: 1e-9)
                XCTAssertEqual(slot.frame.height, clamped.height, accuracy: 1e-9)
            }
            // Filled back to front or front to back, the layers end up the same.
            let slots = template.slots, media = MediaFile(kind: .image, fileName: "a")
            for sequence in [slots, slots.reversed()] {
                var cells: [CollageCell] = []
                for slot in sequence {
                    cells.insert(slot.cell(with: media), at: CollageTemplate.insertionIndex(of: slot.id, order: slots.map(\.id), in: cells))
                }
                XCTAssertEqual(cells.map(\.id), slots.map(\.id))
            }
        }
    }

    func testUpdates() throws {
        for (new, old, expected) in [("0.3.0", "0.2.1", true), ("0.10", "0.9.9", true), ("1.0", "1", false), ("0.2.1", "0.2.1", false),
                                     ("0.2", "0.2.1", false), ("1.0-beta", "0.2", false), ("0.3", "–", false)] {
            XCTAssertEqual(Release.isNewer(new, than: old), expected, "\(new) \(old)")
        }
        let sha = String(repeating: "a", count: 64)
        let json = """
        {"tag_name": "v0.3.0", "assets": [
          {"name": "ok", "browser_download_url": "https://github.com/Yucheng0208/MotionWall/releases/download/v0.3.0/ok", "digest": "sha256:\(sha)"},
          {"name": "unchecked", "browser_download_url": "https://github.com/Yucheng0208/MotionWall/releases/download/v0.3.0/a", "digest": null},
          {"name": "elsewhere", "browser_download_url": "https://example.com/a", "digest": "sha256:\(sha)"}]}
        """
        let release = try JSONDecoder().decode(Release.self, from: Data(json.utf8))
        XCTAssertEqual(release.version, "0.3.0")
        XCTAssertEqual(release.file("ok")?.sha256, sha)
        for name in ["unchecked", "elsewhere", "missing"] { XCTAssertNil(release.file(name), name) }
    }

    func testEveryStringIsTranslated() {
        for key in L10n.allCases {
            XCTAssertNotNil(L10n.table[key], key.rawValue)
            XCTAssertNotNil(L10n.more[key], key.rawValue)
            for language in AppLanguage.concrete { XCTAssertFalse(key.text(language).isEmpty) }
        }
        XCTAssertEqual(AppLanguage.system.resolved(preferred: ["zh-Hant-TW", "en"]), .zhHant)
        XCTAssertEqual(AppLanguage.system.resolved(preferred: ["fr-FR"]), .en)
        for (code, language) in [("zh-Hans-TW", AppLanguage.zhHans), ("zh-CN", .zhHans), ("zh_HK", .zhHant), ("zh-Hant-CN", .zhHant),
                                 ("ja-JP", .ja), ("ko-KR", .ko), ("ms-MY", .ms), ("id-ID", .indonesian), ("in-ID", .indonesian),
                                 ("vi-VN", .vi), ("th-TH", .th), ("en-GB", .en)] {
            XCTAssertEqual(AppLanguage.system.resolved(preferred: [code, "fr-FR"]), language, code)
        }
        // Only the system's own language counts: anything unsupported is English, whatever comes next.
        XCTAssertEqual(AppLanguage.system.resolved(preferred: ["fr-FR", "ja-JP"]), .en)
        XCTAssertEqual(AppLanguage.system.resolved(preferred: []), .en)
    }

    func testStateRoundTripAndRemoval() throws {
        let video = MediaFile(kind: .video, fileName: "a.mov"), gif = MediaFile(kind: .animatedImage, fileName: "b.gif")
        let photo = MediaFile(kind: .image, fileName: "p.jpg")
        var state = AppState()
        let one = Wallpaper(name: "one", source: .media(video), powerStill: .photo(photo))
        let two = Wallpaper(name: "two", source: .collage(Collage(cells: [CollageCell(media: video, frame: .full), CollageCell(media: gif, frame: .full)])), powerStill: .frame(1.5))
        state.wallpapers = [one, two]
        state.defaultWallpaper = one.id
        state.perDisplay = ["D1": two.id]
        XCTAssertEqual(try JSONDecoder().decode(AppState.self, from: JSONEncoder().encode(state)), state)
        XCTAssertEqual(state.wallpaper(forDisplay: "D1"), two)
        XCTAssertEqual(state.wallpaper(forDisplay: "other"), one)
        state.remove(two.id)
        XCTAssertEqual(state.wallpaper(forDisplay: "D1"), one)
        XCTAssertEqual(state.referencedFiles, ["a.mov", "p.jpg"])
    }
}

final class SystemWallpaperTests: XCTestCase {
    var dir: URL!
    var system: SystemWallpaper!
    let manifest = #"{"version":1,"localizationVersion":"26J-1","assets":[{"id":"APPLE","includeInShuffle":true,"categories":["X"]}],"categories":[{"id":"X"}]}"#

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        system = SystemWallpaper(root: dir.appendingPathComponent("w"), backups: dir.appendingPathComponent("b"))
        for sub in ["aerials/manifest", "aerials/videos", "aerials/thumbnails", "Store"] {
            try FileManager.default.createDirectory(at: system.root.appendingPathComponent(sub), withIntermediateDirectories: true)
        }
        try Data(manifest.utf8).write(to: system.manifest)
        try write(store())
    }
    override func tearDown() { try? FileManager.default.removeItem(at: dir) }

    func store() -> [String: Any] {
        let scope: [String: Any] = ["Type": "individual", "Desktop": ["keep": 1], "Idle": ["keep": 2]]
        return ["AllSpacesAndDisplays": scope, "SystemDefault": scope, "Displays": ["D": ["x": 1]],
                "Spaces": ["S1": ["Default": scope, "Displays": ["y": 2]], "S2": ["Displays": [String: Any]()]]]
    }
    func write(_ v: [String: Any]) throws {
        try PropertyListSerialization.data(fromPropertyList: v, format: .binary, options: 0).write(to: system.selection)
    }
    func load() throws -> NSDictionary {
        try XCTUnwrap(PropertyListSerialization.propertyList(from: Data(contentsOf: system.selection), options: [], format: nil) as? NSDictionary)
    }
    func loadManifest() throws -> [String: Any] {
        try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: system.manifest)) as? [String: Any])
    }

    func testInstallReplaceAndUninstall() throws {
        let original = try Data(contentsOf: system.selection)
        try system.check()
        XCTAssertEqual(try Data(contentsOf: system.selection), original)

        let a = UUID().uuidString, b = UUID().uuidString
        try Data([1]).write(to: system.video(a))
        try system.install(id: a, title: "A")
        XCTAssertTrue(system.isInstalled(id: a))
        let after = try load()
        XCTAssertEqual(after["Displays"] as? NSDictionary, ["D": ["x": 1]] as NSDictionary)
        let space = try XCTUnwrap((after["Spaces"] as? [String: Any])?["S1"] as? [String: Any])
        XCTAssertEqual(SystemWallpaper.assetID(in: try XCTUnwrap(space["Default"] as? [String: Any])), a)
        XCTAssertNotNil((space["Default"] as? [String: Any])?["Idle"])

        try Data([2]).write(to: system.video(b))
        try system.install(id: b, title: "B")
        XCTAssertFalse(system.isInstalled(id: a))
        XCTAssertFalse(FileManager.default.fileExists(atPath: system.video(a).path))
        XCTAssertEqual((try loadManifest()["assets"] as? [Any])?.count, 2)

        try system.uninstall()
        XCTAssertEqual(try Data(contentsOf: system.selection), original)
        XCTAssertFalse(FileManager.default.fileExists(atPath: system.video(b).path))
        let expected = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(manifest.utf8)) as? NSDictionary)
        XCTAssertEqual(try loadManifest() as NSDictionary, expected)
    }

    func testRepairAfterCatalogueRefresh() throws {
        let id = UUID().uuidString
        try Data([1]).write(to: system.video(id))
        try system.install(id: id, title: "A")
        XCTAssertFalse(try system.repair(id: id, title: "A"))
        try Data(manifest.utf8).write(to: system.manifest)
        XCTAssertTrue(try system.repair(id: id, title: "A"))
        XCTAssertTrue(system.isInstalled(id: id))
        // The user has since picked something else: leave it alone.
        try Data(manifest.utf8).write(to: system.manifest)
        try write(store())
        XCTAssertFalse(try system.repair(id: id, title: "A"))
    }

    /// macOS 27: Apple's catalogue is read-only, so ours is a separate file.
    func testSeparateCatalogue() throws {
        let apple = dir.appendingPathComponent("apple.json")
        try Data(manifest.utf8).write(to: apple)
        let shared = system.manifest
        system = SystemWallpaper(root: system.root, backups: system.backups, template: apple)
        let original = try Data(contentsOf: system.selection)
        let a = UUID().uuidString, b = UUID().uuidString
        try system.check()
        XCTAssertFalse(FileManager.default.fileExists(atPath: system.manifest.path))
        for id in [a, b] {
            try Data([1]).write(to: system.video(id))
            try system.install(id: id, title: "T")
            XCTAssertTrue(system.isInstalled(id: id))
            XCTAssertEqual((try loadManifest()["assets"] as? [Any])?.count, 2)
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: system.video(a).path))
        XCTAssertFalse(try system.repair(id: b, title: "T"))
        try FileManager.default.removeItem(at: system.manifest)
        XCTAssertTrue(try system.repair(id: b, title: "T"))
        XCTAssertTrue(system.isInstalled(id: b))
        try system.uninstall()
        XCTAssertFalse(FileManager.default.fileExists(atPath: system.manifest.path))
        XCTAssertEqual(try Data(contentsOf: system.selection), original)
        for file in [apple, shared] { XCTAssertEqual(try Data(contentsOf: file), Data(manifest.utf8)) }
    }

    /// What macOS 26 writes while each display has its own wallpaper.
    func testPerDisplayWallpapersAreReplacedAndRestored() throws {
        var s = store()
        s["AllSpacesAndDisplays"] = ["Type": "idle", "Idle": ["keep": 2]]
        try write(s)
        let original = try Data(contentsOf: system.selection)
        let id = UUID().uuidString
        try system.install(id: id, title: "A")
        XCTAssertTrue(system.isInstalled(id: id))
        let after = try load()
        XCTAssertEqual((after["Displays"] as? NSDictionary)?.count, 0)
        XCTAssertEqual(((after["Spaces"] as? [String: Any])?["S1"] as? [String: Any])?["Displays"] as? NSDictionary, [:])
        try system.uninstall()
        XCTAssertEqual(try Data(contentsOf: system.selection), original)
    }

    func testRefusesUnfamiliarLayouts() throws {
        var s = store()
        s["SystemDefault"] = nil
        try write(s)
        let before = try Data(contentsOf: system.selection)
        XCTAssertThrowsError(try system.install(id: UUID().uuidString, title: "")) { XCTAssertEqual($0 as? SystemWallpaperError, .malformed("Index.plist")) }
        XCTAssertEqual(try Data(contentsOf: system.selection), before)
        XCTAssertEqual(try Data(contentsOf: system.manifest), Data(manifest.utf8))

        try write(store())
        try Data("[]".utf8).write(to: system.manifest)
        XCTAssertThrowsError(try system.check()) { XCTAssertEqual($0 as? SystemWallpaperError, .malformed("entries.json")) }
        try FileManager.default.removeItem(at: system.manifest)
        XCTAssertThrowsError(try system.check()) { XCTAssertEqual($0 as? SystemWallpaperError, .notPrepared) }
    }
}
