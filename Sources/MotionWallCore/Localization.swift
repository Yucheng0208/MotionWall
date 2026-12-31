import Foundation

/// To add a language: add a case here, one column in `L10n.more` and the code in `Scripts/build-app.sh`.
/// A test checks completeness.
public enum AppLanguage: String, Codable, CaseIterable, Sendable {
    case system
    case zhHant = "zh-Hant"
    case zhHans = "zh-Hans"
    case en, ja, ko, ms
    /// Indonesian; its code is `id`.
    case indonesian = "id"
    case vi, th

    public static let concrete: [AppLanguage] = [.zhHant, .zhHans, .en, .ja, .ko, .ms, .indonesian, .vi, .th]

    public var nativeName: String {
        switch self {
        case .system: return ""
        case .zhHant: return "繁體中文（臺灣）"
        case .zhHans: return "简体中文"
        case .en: return "English"
        case .ja: return "日本語"
        case .ko: return "한국어"
        case .ms: return "Bahasa Melayu"
        case .indonesian: return "Bahasa Indonesia"
        case .vi: return "Tiếng Việt"
        case .th: return "ไทย"
        }
    }

    /// The system's own language when MotionWall has it, and English for every other language.
    /// Second choices are ignored, so an unsupported system never shows a mix.
    public func resolved(preferred: [String] = Locale.preferredLanguages) -> AppLanguage {
        guard self == .system else { return self }
        let parts = (preferred.first ?? "").split(whereSeparator: { $0 == "-" || $0 == "_" }).map(String.init)
        guard let base = parts.first?.lowercased() else { return .en }
        if base == "zh" {
            if parts.contains("Hant") { return .zhHant }
            if parts.contains("Hans") { return .zhHans }
            return parts.contains(where: ["TW", "HK", "MO"].contains) ? .zhHant : .zhHans
        }
        // "in" is the old code for Indonesian.
        return Self.concrete.first { $0.rawValue == (base == "in" ? "id" : base) } ?? .en
    }
}

public enum L10n: String, CaseIterable, Sendable {
    case library, collage, displays, lockScreen, settings
    case add, delete, cancel, apply, open, quit, error, done, edit, rename, save
    case dropHint, collagePrefix
    case useOnAll, active, scaling, fill, fit, stretch, center
    case powerSaving, powerStill, currentFrame, chosenFrame, customPhoto, choosePhoto, frame, powerStillHint
    case saveLowPower, saveOnBattery, saveBelow, pauseCovered
    case newCollage, addMedia, templates, autoGrid, sideBySide, stacked, onePlusTwo, spaced
    case previewShape, rotation, corners, background, toFront, toBack, collageHint
    case display, sameAsDefault, defaultWallpaper, none
    case lockOff, lockStill, lockVideo, lockExplain, lockVideoExplain, lockNeeds26, lockSource, preparing, lockApplied
    case restoreSystem, lockNotPrepared, lockMalformed, lockChanged
    case general, language, followSystem, appearance, light, dark, launchAtLogin
    case location, latitude, longitude, locationHint
    case addWeb, webAddress, webHint, chooseHTML, invalidAddress, pageAppearance, webLockStillOnly, webNoCollage
    case toggleSidebar
    case templateTitle, templateHint, templateSplit, templateTrio, templateGrid, templateWall, templateCinema, templateSpotlight, fillSlot
    case all, kindVideo, kindGIF, kindHEIC, kindPhoto, kindWeb, heroTitle, heroHint
    case chooseFile, fileCardHint, webCardHint, collageCardHint, starters, startersHint, aurora, ocean
    case checkUpdates, checkingUpdates, upToDate, downloadingUpdate, installingUpdate, newVersion, restartToUpdate, updateFailed, openDownloadPage
    case night, pastel, galaxy, rain, snow, fireflies, sakura, neon, making, nowPlaying, pausedState, noWallpaper, search, noResults
    case details, close, displaysHint, allDisplays, lockOffHint, lockStillHint, lockVideoHint, emptyCollage
    case tagline, version, sourceCode
    case loginHint, loginApproval, openLoginItems
    case pauseAll, resumeAll, unsupportedFile, exportFailed, resetInvalidState

    public func text(_ language: AppLanguage) -> String {
        let row = Self.table[self], more = Self.more[self]
        let text: String?
        switch language.resolved() {
        case .zhHant: text = row?.zh
        case .zhHans: text = more?.zhHans
        case .ja: text = more?.ja
        case .ko: text = more?.ko
        case .ms: text = more?.ms
        case .indonesian: text = more?.id
        case .vi: text = more?.vi
        case .th: text = more?.th
        case .en, .system: text = row?.en
        }
        return text ?? row?.en ?? rawValue
    }

    static let table: [L10n: (zh: String, en: String)] = [
        .library: ("桌布庫", "Library"),
        .collage: ("拼貼", "Collage"),
        .displays: ("螢幕", "Displays"),
        .lockScreen: ("鎖定畫面", "Lock Screen"),
        .settings: ("設定", "Settings"),
        .add: ("加入", "Add"),
        .delete: ("刪除", "Delete"),
        .cancel: ("取消", "Cancel"),
        .apply: ("套用", "Apply"),
        .open: ("開啟 MotionWall", "Open MotionWall"),
        .quit: ("結束", "Quit"),
        .error: ("發生錯誤", "Something went wrong"),
        .done: ("完成", "Done"),
        .edit: ("編輯", "Edit"),
        .rename: ("名稱", "Name"),
        .save: ("儲存", "Save"),
        .dropHint: ("放開以加入", "Drop to add"),
        .collagePrefix: ("拼貼", "Collage"),
        .useOnAll: ("設為桌布", "Set as Wallpaper"),
        .active: ("使用中", "Active"),
        .scaling: ("縮放方式", "Scaling"),
        .fill: ("填滿", "Fill"),
        .fit: ("完整顯示", "Fit"),
        .stretch: ("延展", "Stretch"),
        .center: ("置中", "Center"),
        .powerSaving: ("省電", "Power Saving"),
        .powerStill: ("省電時顯示", "While saving power, show"),
        .currentFrame: ("停在目前畫面", "Current frame"),
        .chosenFrame: ("指定 Frame", "Chosen frame"),
        .customPhoto: ("自訂照片", "Custom photo"),
        .choosePhoto: ("選擇照片…", "Choose Photo…"),
        .frame: ("畫面", "Frame"),
        .powerStillHint: ("每張桌布可以分別設定。", "Each wallpaper has its own choice."),
        .saveLowPower: ("macOS「低耗電模式」開啟時", "When macOS Low Power Mode is on"),
        .saveOnBattery: ("使用電池時", "When on battery"),
        .saveBelow: ("使用電池且電量低於", "On battery, at or below"),
        .pauseCovered: ("桌面被完全遮住時暫停播放", "Pause while the desktop is fully covered"),
        .newCollage: ("新增拼貼", "New Collage"),
        .addMedia: ("加入素材…", "Add Media…"),
        .templates: ("版型", "Templates"),
        .autoGrid: ("自動格狀", "Auto grid"),
        .sideBySide: ("左右並排", "Side by side"),
        .stacked: ("上下堆疊", "Stacked"),
        .onePlusTwo: ("上一下二", "One over two"),
        .spaced: ("格狀留白", "Grid with gaps"),
        .previewShape: ("預覽比例", "Preview shape"),
        .rotation: ("旋轉", "Rotation"),
        .corners: ("圓角", "Corners"),
        .background: ("背景", "Background"),
        .toFront: ("移到最前", "Bring to Front"),
        .toBack: ("移到最後", "Send to Back"),
        .collageHint: ("拖曳移動，拉右下角調整大小。版面會依各螢幕比例自動調整。", "Drag to move, pull the lower-right corner to resize. The layout adapts to each display."),
        .display: ("螢幕", "Display"),
        .sameAsDefault: ("與預設相同", "Same as default"),
        .defaultWallpaper: ("預設桌布", "Default wallpaper"),
        .none: ("無", "None"),
        .lockOff: ("不變更", "Leave unchanged"),
        .lockStill: ("靜態畫面", "Still picture"),
        .lockVideo: ("動態影片（實驗性）", "Animated (experimental)"),
        .lockExplain: ("macOS 的鎖定畫面會沿用系統桌布。MotionWall 執行時桌面由它自己顯示，所以兩邊可以不同；結束 MotionWall 後，桌面會顯示這張圖。", "The Lock Screen uses the system wallpaper. While MotionWall runs it draws the desktop itself, so the two can differ. After you quit, the desktop shows this picture."),
        .lockVideoExplain: ("會把內容轉成 HEVC 影片並登錄為系統的 Aerial 桌布。Apple 沒有公開這個機制，macOS 更新後可能失效。變更前會先備份，並可隨時還原。", "Converts the wallpaper to an HEVC video and registers it as a system Aerial. Apple does not document this, so a macOS update may break it. Your settings are backed up first and can be restored at any time."),
        .lockNeeds26: ("動態鎖定畫面需要 macOS 26 以上。", "The animated Lock Screen needs macOS 26 or later."),
        .lockSource: ("來源桌布", "Wallpaper"),
        .preparing: ("正在轉檔…", "Converting…"),
        .lockApplied: ("已套用。按 Control-Command-Q 鎖定螢幕即可查看。", "Applied. Press Control-Command-Q to lock and see it."),
        .restoreSystem: ("還原系統原本的桌布", "Restore Original System Wallpaper"),
        .lockNotPrepared: ("請先到「系統設定 > 桌布」下載並選用任一動態 Aerial 桌布，關閉「系統設定」後再試一次。", "First open System Settings > Wallpaper, download and select any Aerial, close System Settings, then try again."),
        .lockMalformed: ("這個 macOS 版本的桌布資料格式與預期不同，為了安全，沒有做任何變更。", "This macOS version stores wallpapers in an unfamiliar format, so nothing was changed."),
        .lockChanged: ("macOS 正在更新桌布設定。請關閉「系統設定」後再試一次。", "macOS was updating its wallpaper settings. Close System Settings and try again."),
        .general: ("一般", "General"),
        .language: ("語言", "Language"),
        .followSystem: ("跟隨系統", "Follow System"),
        .appearance: ("外觀", "Appearance"),
        .light: ("Light Mode", "Light Mode"),
        .dark: ("Dark Mode", "Dark Mode"),
        .launchAtLogin: ("開機登入後自動套用", "Apply automatically at login"),
        .location: ("日照位置", "Sun Position"),
        .latitude: ("緯度", "Latitude"),
        .longitude: ("經度", "Longitude"),
        .locationHint: ("供依太陽位置變換的 HEIC 使用。留空時依時區估算，位置只存在這台 Mac。", "Used by HEICs that follow the sun. Leave empty to estimate from your time zone. Stored only on this Mac."),
        .addWeb: ("加入網頁", "Add Web Page"),
        .webAddress: ("網址", "Address"),
        .webHint: ("網頁會持續更新，但無法點選或登入，聲音預設靜音。", "The page stays live, but you cannot click it or sign in. Media is muted."),
        .chooseHTML: ("選擇 HTML 檔…", "Choose HTML File…"),
        .invalidAddress: ("請輸入有效的 http 或 https 網址。", "Enter a valid http or https address."),
        .pageAppearance: ("網頁外觀", "Page appearance"),
        .webLockStillOnly: ("網頁只能用於靜態鎖定畫面。", "Web pages can only be used for a still Lock Screen."),
        .webNoCollage: ("網頁不能放進拼貼：", "Web pages cannot be placed in a collage: "),
        .toggleSidebar: ("顯示或隱藏側邊欄", "Show or Hide Sidebar"),
        .all: ("全部", "All"),
        .kindVideo: ("影片", "Video"),
        .kindGIF: ("GIF", "GIF"),
        .kindHEIC: ("動態 HEIC", "Dynamic HEIC"),
        .kindPhoto: ("圖片", "Photo"),
        .kindWeb: ("網頁", "Web"),
        .heroTitle: ("讓桌面動起來", "Bring your desktop to life"),
        .heroHint: ("把影片、GIF、HEIC 或圖片拖進來，或從下面開始。", "Drop in a video, GIF, HEIC or image, or start below."),
        .chooseFile: ("選擇檔案", "Choose Files"),
        .fileCardHint: ("影片、GIF、HEIC、圖片", "Video, GIF, HEIC, image"),
        .webCardHint: ("把網頁變成桌布", "Turn a page into a wallpaper"),
        .collageCardHint: ("自由拼貼多個素材", "Combine several items freely"),
        .starters: ("內建動態桌布", "Built-in Wallpapers"),
        .startersHint: ("點一下，就會在這台 Mac 上產生並套用。", "Click one to create it on this Mac and use it."),
        .aurora: ("極光", "Aurora"),
        .ocean: ("海浪", "Ocean"),
        .night: ("星夜", "Night Sky"),
        .pastel: ("柔彩", "Pastel"),
        .galaxy: ("銀河", "Galaxy"),
        .rain: ("雨夜", "Rainy Night"),
        .snow: ("雪景", "Snowfall"),
        .fireflies: ("螢火蟲", "Fireflies"),
        .sakura: ("櫻花", "Sakura"),
        .neon: ("霓虹", "Neon"),
        .making: ("產生中…", "Creating…"),
        .nowPlaying: ("正在播放", "Now Playing"),
        .pausedState: ("已暫停", "Paused"),
        .noWallpaper: ("尚未設定桌布", "No wallpaper set"),
        .search: ("搜尋桌布", "Search wallpapers"),
        .noResults: ("找不到符合的桌布", "No matching wallpapers"),
        .details: ("詳細設定", "Details"),
        .close: ("關閉", "Close"),
        .displaysHint: ("選一個螢幕，再挑它要顯示的桌布。", "Select a display, then pick its wallpaper."),
        .allDisplays: ("所有螢幕（預設）", "All displays (default)"),
        .lockOffHint: ("保留系統目前的鎖定畫面", "Keep the current Lock Screen"),
        .lockStillHint: ("用桌布的任一 Frame", "Use any frame of a wallpaper"),
        .lockVideoHint: ("鎖定時播放影片", "Play a video while locked"),
        .emptyCollage: ("加入素材，開始拼貼", "Add media to start your collage"),
        .tagline: ("macOS 動態桌布", "Dynamic wallpapers for macOS"),
        .version: ("版本", "Version"),
        .sourceCode: ("原始碼", "Source Code"),
        .templateTitle: ("拼貼模板", "Collage Templates"),
        .templateHint: ("選一個模板，再放進自己的影片或圖片。", "Pick one, then add your own videos or pictures."),
        .templateSplit: ("雙拼", "Split"),
        .templateTrio: ("主圖三格", "Trio"),
        .templateGrid: ("四格", "Grid"),
        .templateWall: ("照片牆", "Photo Wall"),
        .templateCinema: ("電影橫幅", "Cinema Strips"),
        .templateSpotlight: ("子母畫面", "Picture in Picture"),
        .fillSlot: ("加入素材", "Add media"),
        .loginHint: ("登入後會在背景自動套用桌布，不會開啟視窗。", "Wallpapers are applied in the background when you log in. No window opens."),
        .loginApproval: ("macOS 需要你先允許 MotionWall 在登入時開啟。", "macOS needs you to allow MotionWall to open at login."),
        .openLoginItems: ("開啟登入項目設定", "Open Login Items Settings"),
        .checkUpdates: ("檢查更新", "Check for Updates"),
        .checkingUpdates: ("正在檢查…", "Checking…"),
        .upToDate: ("已經是最新版本。", "MotionWall is up to date."),
        .downloadingUpdate: ("正在下載新版本…", "Downloading the new version…"),
        .installingUpdate: ("正在安裝…", "Installing…"),
        .newVersion: ("新版本：", "New version: "),
        .restartToUpdate: ("重新啟動並更新", "Restart and Update"),
        .updateFailed: ("無法完成更新。請稍後再試，或到下載頁面自行安裝。", "The update could not be completed. Try again later, or install it from the download page."),
        .openDownloadPage: ("打開下載頁面", "Open Download Page"),
        .pauseAll: ("暫停播放", "Pause"),
        .resumeAll: ("繼續播放", "Resume"),
        .unsupportedFile: ("macOS 無法播放或讀取這個檔案：", "macOS cannot play or read this file: "),
        .exportFailed: ("影片轉檔失敗。", "The video could not be converted."),
        .resetInvalidState: ("設定檔無法讀取，已另存備份並使用預設值。", "The settings file could not be read. It was kept as a backup and defaults are in use."),
    ]
}
