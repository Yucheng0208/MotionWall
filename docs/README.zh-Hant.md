<p align="center"><img src="../Assets/logo.png" width="128" alt="MotionWall"></p>
<h1 align="center">MotionWall</h1>
<p align="center"><b>讓你的 Mac 桌面動起來。</b><br>影片、GIF、動態 HEIC、網頁、自由拼貼，都能變成桌面與鎖定畫面的桌布。</p>
<p align="center"><a href="../README.md">English</a> · <b>繁體中文（臺灣）</b> · <a href="README.zh-Hans.md">简体中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.ms.md">Bahasa Melayu</a></p>
<p align="center"><a href="https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg"><b>下載 macOS 版</b></a><br><sub>macOS 14 以上 · Apple 晶片與 Intel · 免費開源</sub></p>
<p align="center"><img src="../Assets/screenshots/zh-Hant.png" width="760" alt="MotionWall 的拼貼模板"></p>

## 功能

- **什麼都能播**：macOS 能播放的影片（MP4、MOV 等）、GIF、APNG、動態 HEIC、JPEG、PNG
- **內建桌布**：極光、海浪、星夜、柔彩，點一下就在你的 Mac 上產生並套用
- **自由拼貼**：從 6 款模板開始，再拖曳、縮放、旋轉、調整圓角，影片和 GIF 可以混用
- **網頁桌布**：網址或本機 HTML 檔都能當桌布，每頁可以各自選 Light 或 Dark
- **鎖定畫面**：用任一 frame 當靜態畫面，macOS 26 以上還能播放動態影片（實驗性）
- **支援多螢幕**：所有螢幕共用一張，或每個螢幕各選一張；可填滿、完整顯示、延展或置中
- **省電**：低耗電模式或使用電池時，改為顯示目前畫面、指定的 frame 或自訂照片；桌面被遮住時自動暫停
- **開機自動套用**：登入後在背景套用桌布，不會跳出視窗
- **六種語言、Light / Dark Mode**：跟隨系統，也可以自己選

## 安裝

下載 **[MotionWall.dmg](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg)**，打開後把 MotionWall 拖進「應用程式」。

或在「終端機」貼上這一行，以後更新也用同一行：

```bash
curl -fL https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.zip -o /tmp/MotionWall.zip && { pkill -x MotionWall; sleep 1; rm -rf /Applications/MotionWall.app; ditto -x -k /tmp/MotionWall.zip /Applications && open /Applications/MotionWall.app; }
```

> [!NOTE]
> MotionWall 沒有經過 Apple 公證。如果是用瀏覽器下載，第一次打開會被 macOS 擋下，請到「**系統設定 > 隱私權與安全性**」按「**強制打開**」。

## 開始使用

1. 在「**桌布庫**」點一款內建桌布，或把自己的檔案拖進來。
2. 想做拼貼，到「**拼貼**」選一個模板，再把素材放進格子。
3. 想要每次開機自動套用，打開「**設定 > 開機登入後自動套用**」。

### 動態鎖定畫面

需要 macOS 26 以上。

1. 先到「**系統設定 > 桌布**」，下載並選用任一款 Apple 的 Aerial 動態桌布（只需要做一次）。
2. 在 MotionWall 的「**鎖定畫面**」選「**動態影片（實驗性）**」，再按「**套用**」。
3. 按 Control-Command-Q 鎖定螢幕，就能看到效果。

> [!WARNING]
> 這個功能用的是 Apple 沒有公開的機制，macOS 更新後可能失效。App 變更前會先備份設定。移除 App 前，請先按「**還原系統原本的桌布**」。

## 使用須知

- 不支援 MKV 和 WebM 影片。
- 網頁桌布不能點選或登入；用在鎖定畫面時只能是靜態畫面。
- 所有螢幕會共用同一個動態鎖定畫面。
- 目前是早期版本。動態鎖定畫面已在 macOS 27 上確認會播放；在 macOS 26 上只確認會載入影片。

<details>
<summary><b>鎖定畫面的運作方式</b></summary>

macOS 沒有單獨設定鎖定畫面桌布的公開 API，鎖定畫面會沿用系統桌布。MotionWall 用自己的視窗畫桌面，再更換底下的系統桌布，所以兩者可以不同。

- **靜態畫面**：使用公開 API `setDesktopImageURL`。
- **動態影片**：把桌布轉成 HEVC，登錄為系統的 Aerial 桌布；過程會修改 `~/Library/Application Support/com.apple.wallpaper` 內的檔案，並重新啟動 `WallpaperAgent`。macOS 27 改用自己的目錄檔（位於 `aerials/motionwall`），並透過 `com.apple.wallpaper.aerial` 的兩項設定指定。格式與預期不符時，不會寫入任何內容。
- 備份存放在 `~/Library/Application Support/MotionWall/Backups`。

</details>

## 自行編譯

需要 macOS 14 以上，以及 Xcode 或 Command Line Tools（Swift 5.9 以上）。

```bash
git clone https://github.com/Yucheng0208/MotionWall.git
cd MotionWall
Scripts/build-app.sh --install
```

這會編譯 App、複製到「應用程式」並打開。`Scripts/build-dmg.sh` 可以再包成 `.dmg`；`swift test` 會執行測試（需要完整的 Xcode）。

要新增語言，請在 `Localization.swift` 加一個 case、在 `Translations.swift` 加一欄文字，並把語言代碼加進 `Scripts/build-app.sh`。

## 致謝與授權

系統桌布的檔案格式參考了 [AerialDrop](https://github.com/YapWH1208/AerialDrop)、[Mural](https://github.com/da-the-dev/mural) 與 [Kumo](https://github.com/ItzSudhan/kumo) 的公開研究，程式碼為重新撰寫。

Copyright (C) 2026 Yu-Cheng Chang。本專案採用 [GNU General Public License v3.0](../LICENSE)（`GPL-3.0-only`）：可以自由使用、修改與散布，但散布修改版時，必須以相同授權公開原始碼。
