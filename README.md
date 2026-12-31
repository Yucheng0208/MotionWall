<p align="center"><img src="Assets/hero/en.webp" width="100%" alt="The MotionWall library"></p>
<p align="center">Videos, GIFs, dynamic HEICs, web pages and your own collages, as wallpaper on the desktop and the Lock Screen.</p>
<p align="center">
<a href="https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall-Setup.exe"><img src="https://img.shields.io/badge/Download-Windows-0a84ff?style=for-the-badge&amp;labelColor=1d1830" height="40" alt="Download Windows"></a>
<a href="https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg"><img src="https://img.shields.io/badge/Download-macOS-8b5cff?style=for-the-badge&amp;labelColor=1d1830&amp;logo=apple&amp;logoColor=white" height="40" alt="Download macOS"></a>
<a href="https://github.com/Yucheng0208/MotionWall/releases/latest/download/motionwall.deb"><img src="https://img.shields.io/badge/Download-Linux-ff5fa8?style=for-the-badge&amp;labelColor=1d1830&amp;logo=linux&amp;logoColor=white" height="40" alt="Download Linux"></a>
</p>
<p align="center"><sub>macOS 14+ · Windows 10 / 11 · Linux · Free and open source</sub></p>
<p align="center"><b>English</b> · <a href="docs/README.zh-Hant.md">繁體中文（臺灣）</a> · <a href="docs/README.zh-Hans.md">简体中文</a> · <a href="docs/README.ja.md">日本語</a> · <a href="docs/README.ko.md">한국어</a> · <a href="docs/README.ms.md">Bahasa Melayu</a> · <a href="docs/README.id.md">Bahasa Indonesia</a> · <a href="docs/README.vi.md">Tiếng Việt</a> · <a href="docs/README.th.md">ไทย</a></p>

<p align="center"><img src="Assets/gallery.webp" width="100%" alt="Ten built-in wallpapers, created on your own computer with one click"><br><sub>Ten built-in wallpapers, created on your own computer with one click</sub></p>

## Features

<table>
<tr>
<td width="33%" valign="top"><b>Plays almost anything</b><br>MP4, MOV and other videos, GIF, APNG, dynamic HEIC, JPEG and PNG</td>
<td width="33%" valign="top"><b>Ten built-in wallpapers</b><br>Aurora, Ocean, Night Sky, Pastel, Galaxy, Rainy Night, Snowfall, Fireflies, Sakura and Neon</td>
<td width="33%" valign="top"><b>Collages</b><br>Six templates to start from. Drag, resize, rotate, round the corners, and mix videos with GIFs</td>
</tr>
<tr>
<td width="33%" valign="top"><b>Web pages</b><br>A web address or a local HTML file as a live wallpaper, each with its own Light or Dark look</td>
<td width="33%" valign="top"><b>Lock Screen</b><br>Any frame as a still picture, or an animated video on macOS 26 and later (experimental)</td>
<td width="33%" valign="top"><b>Every display</b><br>One wallpaper for all or a different one for each, with Fill, Fit, Stretch or Center</td>
</tr>
<tr>
<td width="33%" valign="top"><b>Saves power</b><br>Shows a still picture in power saving mode or on battery, and pauses while the desktop is covered</td>
<td width="33%" valign="top"><b>Applies at login</b><br>Wallpapers come back in the background, without opening a window</td>
<td width="33%" valign="top"><b>Easy to read</b><br>Nine languages, Light and Dark, and a sidebar with large text and buttons</td>
</tr>
</table>

## Platforms

| | System | Extra video formats | Lock Screen |
| --- | --- | --- | --- |
| **macOS** | 14 or later, Apple silicon and Intel | – | Still picture; animated on macOS 26 and later (experimental) |
| **Windows** | 10 or 11, 64-bit | MKV, WebM | Still picture |
| **Linux** | 64-bit, X11 or XWayland | MKV, WebM | Still picture on GNOME, KDE Plasma, Cinnamon and MATE |

## Install

To update later, open **Settings > Check for Updates** in MotionWall. It only looks for a new version when you click the button.

### Windows

Download **[MotionWall-Setup.exe](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall-Setup.exe)** and open it. To run it without installing, use [MotionWall-Windows.zip](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall-Windows.zip).

> [!NOTE]
> MotionWall is not signed, so Windows SmartScreen may stop the first launch: click **More info**, then **Run anyway**.

### macOS

Download **[MotionWall.dmg](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg)**, open it and drag MotionWall into Applications.

Or paste this line into Terminal. Use the same line to update:

```bash
curl -fL https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.zip -o /tmp/MotionWall.zip && { pkill -x MotionWall; sleep 1; rm -rf /Applications/MotionWall.app; ditto -x -k /tmp/MotionWall.zip /Applications && open /Applications/MotionWall.app; }
```

> [!NOTE]
> MotionWall is not notarized by Apple. If you downloaded it with a browser, macOS blocks the first launch: open **System Settings > Privacy & Security** and click **Open Anyway**.

### Linux

On Ubuntu, Debian and related systems, paste this line. Use the same line to update:

```bash
curl -fL https://github.com/Yucheng0208/MotionWall/releases/latest/download/motionwall.deb -o /tmp/motionwall.deb && sudo apt install -y /tmp/motionwall.deb
```

On other distributions, download [MotionWall.AppImage](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.AppImage), allow it to run as a program and open it.

## Get started

1. Open **Library** and click a built-in wallpaper, or drop in your own files.
2. To make a collage, open **Collage**, pick a template and fill its places.
3. To apply wallpapers at every login, turn on **Settings > Apply automatically at login**.

### Animated Lock Screen (macOS)

Needs macOS 26 or later.

1. Open **System Settings > Wallpaper** once, then download and select any Apple Aerial.
2. In MotionWall, open **Lock Screen**, choose **Animated (experimental)** and click **Apply**.
3. Press Control-Command-Q to lock the screen and see it.

> [!WARNING]
> This relies on a part of macOS that Apple does not document, so a system update may break it. Your settings are backed up first. Click **Restore Original System Wallpaper** before you delete the app.

## Good to know

- MKV and WebM videos work on Windows and Linux, but not on macOS.
- You cannot click or sign in to a web page wallpaper. On the Lock Screen, web pages work as still pictures only.
- On macOS, all displays share one animated Lock Screen. It has been seen playing on macOS 27; on macOS 26 only loading has been confirmed.
- The Windows and Linux versions are new. On Linux, some desktops may hide their icons behind the wallpaper, and Sway and Hyprland are not supported.
- If a system language is not supported, MotionWall uses English. You can choose another language in Settings.

<details>
<summary><b>How the Lock Screen works</b></summary>

macOS has no public API for a separate Lock Screen wallpaper: the Lock Screen shows the system wallpaper. MotionWall draws the desktop in its own window and changes the system wallpaper underneath, so the two can differ.

- **Still picture:** uses the public `setDesktopImageURL` API.
- **Animated:** converts the wallpaper to HEVC and registers it as a system Aerial, by editing files in `~/Library/Application Support/com.apple.wallpaper` and restarting `WallpaperAgent`. On macOS 27 it uses its own catalogue in `aerials/motionwall`, selected with two settings in `com.apple.wallpaper.aerial`. If the format is unfamiliar, nothing is written.
- Backups are kept in `~/Library/Application Support/MotionWall/Backups`.

</details>

## Build from source

The macOS app needs macOS 14 or later, and Xcode or the Command Line Tools (Swift 5.9 or later).

```bash
git clone https://github.com/Yucheng0208/MotionWall.git
cd MotionWall
Scripts/build-app.sh --install
```

This builds the app, copies it to Applications and opens it. `Scripts/build-dmg.sh` packs it into a disk image, and `swift test` runs the tests (needs the full Xcode).

The Windows and Linux app is in `desktop` and needs Node.js 22 or later. `npm run dist` builds the installers for the system you are on, and `npm test` runs the tests.

```bash
cd desktop
npm ci
npm start
```

To add a language, add a case in `Localization.swift`, a column in `Translations.swift` and the code in `Scripts/build-app.sh`, then run `npm run strings` in `desktop` and add its own texts to `desktop/src/shared/i18n.js`.

## Credits and licence

The system wallpaper formats were understood with the help of public research by [AerialDrop](https://github.com/YapWH1208/AerialDrop), [Mural](https://github.com/da-the-dev/mural) and [Kumo](https://github.com/ItzSudhan/kumo). The code here was written anew.

Copyright (C) 2026 Yu-Cheng Chang. Released under the [GNU General Public License v3.0](LICENSE) (`GPL-3.0-only`): you may use, change and share it, but changed versions you distribute must be open source under the same licence.
