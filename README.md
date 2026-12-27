<p align="center"><img src="Assets/logo.png" width="128" alt="MotionWall logo"></p>

# MotionWall

macOS 動態桌布 App：影片、GIF / APNG、動態 HEIC、圖片與自由拼貼，並可更換鎖定畫面。

> **狀態**：早期版本。已在 macOS 15 與 26 的 CI 上編譯並啟動，也確認能在 macOS 27 上打開，但尚未完整測試所有功能。動態鎖定畫面為實驗性功能：已確認 macOS 26 會載入影片，尚未確認鎖定時的播放效果。

## 安裝

需要 macOS 14 以上，支援 Apple 晶片與 Intel。

下載 [MotionWall.dmg](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg)，打開後把 MotionWall 拖進「應用程式」。或在「終端機」貼上這行，更新也用同一行：

```bash
curl -fL https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.zip -o /tmp/MotionWall.zip && { pkill -x MotionWall; sleep 1; rm -rf /Applications/MotionWall.app; ditto -x -k /tmp/MotionWall.zip /Applications && open /Applications/MotionWall.app; }
```

App 沒有經過 Apple 公證。用瀏覽器下載時，第一次開啟會被擋下，請到「系統設定 > 隱私權與安全性」允許；用終端機安裝則不會。

## 建置

需要 macOS 14 以上，以及 Xcode 或 Command Line Tools（Swift 5.9 以上）。

```bash
Scripts/build-app.sh --install
```

會產生 `dist/MotionWall.app`，複製到 `/Applications` 並開啟。`Scripts/build-dmg.sh` 可再包成 `.dmg`。單元測試用 `swift test`（需要完整的 Xcode）。

## 功能

| 功能 | 說明 |
| --- | --- |
| 內建桌布 | 極光、海浪、星夜、柔彩，在本機產生成循環影片 |
| 格式 | macOS 能播放的影片（MP4、MOV…）、GIF、APNG、HEIC、JPEG、PNG。不支援 MKV / WebM 影片 |
| 網頁 | 網址或本機 HTML 檔，每頁可個別選 Light / Dark；不能點選、登入或放進拼貼，鎖定畫面只能用靜態 |
| 開機自動套用 | 在設定或選單列開啟後，登入時於背景套用，不開視窗 |
| 動態 HEIC | 依太陽位置、時間或 Light / Dark Mode 換圖 |
| 拼貼 | 6 款模板（雙拼、主圖三格、四格、照片牆、電影橫幅、子母畫面）；拖曳、縮放、旋轉、圓角、圖層順序、版型、背景色，影片與 GIF 可混用 |
| 螢幕 | 每個螢幕可各自設定；Fill / Fit / Stretch / Center |
| 省電 | 低耗電模式、使用電池或低電量時觸發；每張桌布可選目前畫面、指定 frame 或自訂照片 |
| 介面 | 繁體中文（臺灣）、简体中文、English、日本語、한국어、Bahasa Melayu、Light / Dark / 跟隨系統、視窗尺寸自動修正 |

## 鎖定畫面的運作方式

macOS 沒有「鎖定畫面桌布」的公開 API，鎖定畫面會沿用系統桌布。MotionWall 用自己的視窗畫桌面，再更換底下的系統桌布，所以兩者可以不同。

- **靜態畫面**（macOS 14 以上）：使用公開 API `setDesktopImageURL`。
- **動態影片**（macOS 26 以上，實驗性）：把內容轉成 HEVC，登錄為系統的 Aerial 桌布。會修改 `~/Library/Application Support/com.apple.wallpaper` 內的 `entries.json` 與 `Index.plist`，並重新啟動 `WallpaperAgent`。
  - 第一次使用前，請到「系統設定 > 桌布」下載並選用任一 Aerial。
  - macOS 27 改為使用獨立的目錄檔 `aerials/motionwall/entries.json`，並設定 `com.apple.wallpaper.aerial` 的 `AerialManifestLocalPathOverride` 與 `AerialManifestForceLocal`；還原時會恢復原本的值。動態鎖定畫面尚未在 macOS 27 上實測。
  - 所有螢幕與空間會共用同一個動態鎖定畫面。
  - 這是未公開的格式，macOS 更新後可能失效。格式與預期不符時，App 會拒絕寫入。
  - 備份在 `~/Library/Application Support/MotionWall/Backups`。

「還原系統原本的桌布」會移除 Aerial 項目並換回先前的圖片。如果原本用的是 Apple 的動態桌布，靜態模式不一定能完整還原，請到系統設定重新選取。移除 App 前請先按還原。

## 結構

- `Sources/MotionWallCore`：純 Foundation 邏輯（版面、省電規則、HEIC 排程、系統桌布檔案、翻譯）
- `Sources/MotionWall`：macOS App
- 新增語言：在 `Localization.swift` 加一個 case、在 `Translations.swift` 加一欄文字，並把代碼加進 `Scripts/build-app.sh`

## 參考

系統桌布的檔案格式參考了 [AerialDrop](https://github.com/YapWH1208/AerialDrop) 、[Mural](https://github.com/da-the-dev/mural) 與 [Kumo](https://github.com/ItzSudhan/kumo) 的公開研究；程式碼為重新撰寫。

## 授權

Copyright (C) 2026 Yu-Cheng Chang

本專案採用 [GNU General Public License v3.0](LICENSE)（`GPL-3.0-only`）。可以自由使用、修改與散布，但散布修改版時必須以相同授權公開原始碼。
