<p align="center"><img src="../Assets/logo.png" width="128" alt="MotionWall"></p>
<h1 align="center">MotionWall</h1>
<p align="center"><b>让你的 Mac 桌面动起来。</b><br>视频、GIF、动态 HEIC、网页、自由拼贴，都能变成桌面和锁定屏幕的壁纸。</p>
<p align="center"><a href="../README.md">English</a> · <a href="README.zh-Hant.md">繁體中文（臺灣）</a> · <b>简体中文</b> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.ms.md">Bahasa Melayu</a></p>
<p align="center"><a href="https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg"><b>下载 macOS 版</b></a><br><sub>macOS 14 或更高版本 · Apple 芯片与 Intel · 免费开源</sub></p>
<p align="center"><img src="../Assets/screenshots/zh-Hans.png" width="760" alt="MotionWall 的壁纸库"></p>

## 功能

- **什么都能播**：macOS 能播放的视频（MP4、MOV 等）、GIF、APNG、动态 HEIC、JPEG、PNG
- **内置壁纸**：极光、海浪、星夜、柔彩，点一下就在你的 Mac 上生成并应用
- **自由拼贴**：从 6 款模板开始，再拖动、缩放、旋转、调整圆角，视频和 GIF 可以混用
- **网页壁纸**：网址或本地 HTML 文件都能当壁纸，每个网页可以单独选择浅色或深色
- **锁定屏幕**：用任意一帧作为静态画面，macOS 26 或更高版本还能播放动态视频（实验性）
- **支持多显示器**：所有显示器共用一张，或每台各选一张；可填充、完整显示、拉伸或居中
- **省电**：低电量模式或使用电池时，改为显示当前画面、指定帧或自定义照片；桌面被遮住时自动暂停
- **登录后自动应用**：登录后在后台应用壁纸，不会弹出窗口
- **六种语言、浅色与深色模式**：跟随系统，也可以自己选择

## 安装

下载 **[MotionWall.dmg](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg)**，打开后把 MotionWall 拖进“应用程序”。

或在“终端”粘贴这一行，以后更新也用同一行：

```bash
curl -fL https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.zip -o /tmp/MotionWall.zip && { pkill -x MotionWall; sleep 1; rm -rf /Applications/MotionWall.app; ditto -x -k /tmp/MotionWall.zip /Applications && open /Applications/MotionWall.app; }
```

> [!NOTE]
> MotionWall 没有经过 Apple 公证。如果是用浏览器下载，第一次打开会被 macOS 拦下，请前往“**系统设置 > 隐私与安全性**”，点按“**仍要打开**”。

## 开始使用

1. 在“**壁纸库**”点一款内置壁纸，或把自己的文件拖进来。
2. 想做拼贴，前往“**拼贴**”选择一个模板，再把素材放进格子。
3. 想在每次登录时自动应用，打开“**设置 > 登录后自动应用**”。

### 动态锁定屏幕

需要 macOS 26 或更高版本。

1. 先前往“**系统设置 > 壁纸**”，下载并选用任意一款 Apple 的 Aerial 动态壁纸（只需做一次）。
2. 在 MotionWall 的“**锁定屏幕**”选择“**动态视频（实验性）**”，再点按“**应用**”。
3. 按 Control-Command-Q 锁定屏幕，就能看到效果。

> [!WARNING]
> 这个功能使用的是 Apple 没有公开的机制，macOS 更新后可能失效。App 更改前会先备份设置。移除 App 前，请先点按“**还原系统原来的壁纸**”。

## 使用须知

- 不支持 MKV 和 WebM 视频。
- 网页壁纸无法点击或登录；用于锁定屏幕时只能是静态画面。
- 所有显示器会共用同一个动态锁定屏幕。
- 目前是早期版本。动态锁定屏幕已在 macOS 27 上确认会播放；在 macOS 26 上只确认会加载视频。

<details>
<summary><b>锁定屏幕的工作方式</b></summary>

macOS 没有单独设置锁定屏幕壁纸的公开 API，锁定屏幕会沿用系统壁纸。MotionWall 用自己的窗口绘制桌面，再更换底下的系统壁纸，所以两者可以不同。

- **静态画面**：使用公开 API `setDesktopImageURL`。
- **动态视频**：把壁纸转换为 HEVC，注册为系统的 Aerial 壁纸；过程中会修改 `~/Library/Application Support/com.apple.wallpaper` 内的文件，并重新启动 `WallpaperAgent`。macOS 27 改用自己的目录文件（位于 `aerials/motionwall`），并通过 `com.apple.wallpaper.aerial` 的两项设置指定。格式与预期不符时，不会写入任何内容。
- 备份存放在 `~/Library/Application Support/MotionWall/Backups`。

</details>

## 自行编译

需要 macOS 14 或更高版本，以及 Xcode 或 Command Line Tools（Swift 5.9 或更高版本）。

```bash
git clone https://github.com/Yucheng0208/MotionWall.git
cd MotionWall
Scripts/build-app.sh --install
```

这会编译 App、复制到“应用程序”并打开。`Scripts/build-dmg.sh` 可以再打包成 `.dmg`；`swift test` 会运行测试（需要完整的 Xcode）。

要新增语言，请在 `Localization.swift` 添加一个 case、在 `Translations.swift` 添加一列文字，并把语言代码加进 `Scripts/build-app.sh`。

## 致谢与许可

系统壁纸的文件格式参考了 [AerialDrop](https://github.com/YapWH1208/AerialDrop)、[Mural](https://github.com/da-the-dev/mural) 和 [Kumo](https://github.com/ItzSudhan/kumo) 的公开研究，代码为重新编写。

Copyright (C) 2026 Yu-Cheng Chang。本项目采用 [GNU General Public License v3.0](../LICENSE)（`GPL-3.0-only`）：可以自由使用、修改和分发，但分发修改版时，必须以相同许可公开源代码。
