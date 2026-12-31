<p align="center"><img src="../Assets/hero/zh-Hans.webp" width="100%" alt="MotionWall 的壁纸库"></p>
<p align="center">视频、GIF、动态 HEIC、网页、自由拼贴，都能变成桌面和锁定屏幕的壁纸。</p>
<p align="center">
<a href="https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall-Setup.exe"><img src="https://img.shields.io/badge/%E4%B8%8B%E8%BD%BD-Windows-0a84ff?style=for-the-badge&amp;labelColor=1d1830" height="40" alt="下载 Windows"></a>
<a href="https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg"><img src="https://img.shields.io/badge/%E4%B8%8B%E8%BD%BD-macOS-8b5cff?style=for-the-badge&amp;labelColor=1d1830&amp;logo=apple&amp;logoColor=white" height="40" alt="下载 macOS"></a>
<a href="https://github.com/Yucheng0208/MotionWall/releases/latest/download/motionwall.deb"><img src="https://img.shields.io/badge/%E4%B8%8B%E8%BD%BD-Linux-ff5fa8?style=for-the-badge&amp;labelColor=1d1830&amp;logo=linux&amp;logoColor=white" height="40" alt="下载 Linux"></a>
</p>
<p align="center"><sub>macOS 14 或更高版本 · Windows 10 / 11 · Linux · 免费开源</sub></p>
<p align="center"><a href="../README.md">English</a> · <a href="README.zh-Hant.md">繁體中文（臺灣）</a> · <b>简体中文</b> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.ms.md">Bahasa Melayu</a> · <a href="README.id.md">Bahasa Indonesia</a> · <a href="README.vi.md">Tiếng Việt</a> · <a href="README.th.md">ไทย</a></p>

<p align="center"><img src="../Assets/gallery.webp" width="100%" alt="十款内置壁纸，点一下就在你的电脑上生成"><br><sub>十款内置壁纸，点一下就在你的电脑上生成</sub></p>

## 功能

<table>
<tr>
<td width="33%" valign="top"><b>什么都能播</b><br>MP4、MOV 等视频、GIF、APNG、动态 HEIC、JPEG、PNG</td>
<td width="33%" valign="top"><b>十款内置壁纸</b><br>极光、海浪、星夜、柔彩、银河、雨夜、雪景、萤火虫、樱花、霓虹</td>
<td width="33%" valign="top"><b>自由拼贴</b><br>从 6 款模板开始，拖动、缩放、旋转、调整圆角，视频和 GIF 可以混用</td>
</tr>
<tr>
<td width="33%" valign="top"><b>网页壁纸</b><br>网址或本地 HTML 文件都能当壁纸，每个网页可以单独选择浅色或深色</td>
<td width="33%" valign="top"><b>锁定屏幕</b><br>用任意一帧作为静态画面，macOS 26 或更高版本还能播放动态视频（实验性）</td>
<td width="33%" valign="top"><b>支持多显示器</b><br>全部共用一张，或每台各选一张；可填充、完整显示、拉伸或居中</td>
</tr>
<tr>
<td width="33%" valign="top"><b>省电</b><br>省电模式或使用电池时改为静态画面，桌面被遮住时自动暂停</td>
<td width="33%" valign="top"><b>登录后自动应用</b><br>登录后在后台应用壁纸，不会弹出窗口</td>
<td width="33%" valign="top"><b>清晰易读</b><br>九种语言、浅色与深色模式，侧边栏采用大字和大按钮</td>
</tr>
</table>

## 支持平台

| | 系统要求 | 额外视频格式 | 锁定屏幕 |
| --- | --- | --- | --- |
| **macOS** | 14 或更高版本，Apple 芯片与 Intel | – | 静态画面；macOS 26 或更高版本可用动态视频（实验性） |
| **Windows** | 10 或 11，64 位 | MKV, WebM | 静态画面 |
| **Linux** | 64 位，X11 或 XWayland | MKV, WebM | 静态画面（GNOME、KDE Plasma、Cinnamon、MATE） |

## 安装

以后要更新，在 MotionWall 打开“**设置 > 检查更新**”即可。只有点击按钮时才会检查新版本。

### Windows

下载 **[MotionWall-Setup.exe](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall-Setup.exe)** 并打开。不想安装的话，可以改用 [MotionWall-Windows.zip](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall-Windows.zip)。

> [!NOTE]
> MotionWall 没有数字签名，第一次打开可能会被 Windows SmartScreen 拦下，请点击“**更多信息**”，再点击“**仍要运行**”。

### macOS

下载 **[MotionWall.dmg](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg)**，打开后把 MotionWall 拖进“应用程序”。

或在“终端”粘贴这一行，以后更新也用同一行：

```bash
curl -fL https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.zip -o /tmp/MotionWall.zip && { pkill -x MotionWall; sleep 1; rm -rf /Applications/MotionWall.app; ditto -x -k /tmp/MotionWall.zip /Applications && open /Applications/MotionWall.app; }
```

> [!NOTE]
> MotionWall 没有经过 Apple 公证。如果是用浏览器下载，第一次打开会被 macOS 拦下，请前往“**系统设置 > 隐私与安全性**”，点按“**仍要打开**”。

### Linux

Ubuntu、Debian 及同系列的系统，粘贴这一行即可，以后更新也用同一行：

```bash
curl -fL https://github.com/Yucheng0208/MotionWall/releases/latest/download/motionwall.deb -o /tmp/motionwall.deb && sudo apt install -y /tmp/motionwall.deb
```

其他发行版请下载 [MotionWall.AppImage](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.AppImage)，允许它作为程序运行后打开。

## 开始使用

1. 在“**壁纸库**”点一款内置壁纸，或把自己的文件拖进来。
2. 想做拼贴，前往“**拼贴**”选择一个模板，再把素材放进格子。
3. 想在每次登录时自动应用，打开“**设置 > 登录后自动应用**”。

### 动态锁定屏幕（macOS）

需要 macOS 26 或更高版本。

1. 先前往“**系统设置 > 壁纸**”，下载并选用任意一款 Apple 的 Aerial 动态壁纸（只需做一次）。
2. 在 MotionWall 的“**锁定屏幕**”选择“**动态视频（实验性）**”，再点按“**应用**”。
3. 按 Control-Command-Q 锁定屏幕，就能看到效果。

> [!WARNING]
> 这个功能使用的是 Apple 没有公开的机制，macOS 更新后可能失效。App 更改前会先备份设置。移除 App 前，请先点按“**还原系统原来的壁纸**”。

## 使用须知

- MKV 和 WebM 视频可以在 Windows 和 Linux 使用，macOS 不支持。
- 网页壁纸无法点击或登录；用于锁定屏幕时只能是静态画面。
- macOS 的所有显示器会共用同一个动态锁定屏幕。已在 macOS 27 上确认会播放；在 macOS 26 上只确认会加载视频。
- Windows 和 Linux 版刚推出。在 Linux 上，部分桌面环境的图标可能会被壁纸盖住；不支持 Sway 和 Hyprland。
- 系统语言不在支持范围时，MotionWall 会使用英文，也可以在“设置”中自己选择。

<details>
<summary><b>锁定屏幕的工作方式</b></summary>

macOS 没有单独设置锁定屏幕壁纸的公开 API，锁定屏幕会沿用系统壁纸。MotionWall 用自己的窗口绘制桌面，再更换底下的系统壁纸，所以两者可以不同。

- **静态画面**：使用公开 API `setDesktopImageURL`。
- **动态视频**：把壁纸转换为 HEVC，注册为系统的 Aerial 壁纸；过程中会修改 `~/Library/Application Support/com.apple.wallpaper` 内的文件，并重新启动 `WallpaperAgent`。macOS 27 改用自己的目录文件（位于 `aerials/motionwall`），并通过 `com.apple.wallpaper.aerial` 的两项设置指定。格式与预期不符时，不会写入任何内容。
- 备份存放在 `~/Library/Application Support/MotionWall/Backups`。

</details>

## 自行编译

macOS 版需要 macOS 14 或更高版本，以及 Xcode 或 Command Line Tools（Swift 5.9 或更高版本）。

```bash
git clone https://github.com/Yucheng0208/MotionWall.git
cd MotionWall
Scripts/build-app.sh --install
```

这会编译 App、复制到“应用程序”并打开。`Scripts/build-dmg.sh` 可以再打包成 `.dmg`；`swift test` 会运行测试（需要完整的 Xcode）。

Windows 和 Linux 版在 `desktop` 文件夹，需要 Node.js 22 或更高版本。`npm run dist` 会生成当前系统的安装文件，`npm test` 会运行测试。

```bash
cd desktop
npm ci
npm start
```

要新增语言，请在 `Localization.swift` 添加一个 case、在 `Translations.swift` 添加一列文字，并把语言代码加进 `Scripts/build-app.sh`；再到 `desktop` 运行 `npm run strings`，并在 `desktop/src/shared/i18n.js` 补上该版专用的文字。

## 致谢与许可

系统壁纸的文件格式参考了 [AerialDrop](https://github.com/YapWH1208/AerialDrop)、[Mural](https://github.com/da-the-dev/mural) 和 [Kumo](https://github.com/ItzSudhan/kumo) 的公开研究，代码为重新编写。

Copyright (C) 2026 Yu-Cheng Chang。本项目采用 [GNU General Public License v3.0](../LICENSE)（`GPL-3.0-only`）：可以自由使用、修改和分发，但分发修改版时，必须以相同许可公开源代码。
