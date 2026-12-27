<p align="center"><img src="Assets/logo.png" width="128" alt="MotionWall"></p>
<h1 align="center">MotionWall</h1>
<p align="center"><b>Bring your Mac desktop to life.</b><br>Videos, GIFs, dynamic HEICs, web pages and your own collages, as wallpaper on the desktop and the Lock Screen.</p>
<p align="center"><b>English</b> · <a href="docs/README.zh-Hant.md">繁體中文（臺灣）</a> · <a href="docs/README.zh-Hans.md">简体中文</a> · <a href="docs/README.ja.md">日本語</a> · <a href="docs/README.ko.md">한국어</a> · <a href="docs/README.ms.md">Bahasa Melayu</a></p>
<p align="center"><a href="https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg"><b>Download for macOS</b></a><br><sub>macOS 14 or later · Apple silicon and Intel · Free and open source</sub></p>
<p align="center"><img src="Assets/screenshots/en.png" width="760" alt="The MotionWall library"></p>

## Features

- **Plays almost anything**: videos macOS can play (MP4, MOV and more), GIF, APNG, dynamic HEIC, JPEG and PNG
- **Built-in wallpapers**: Aurora, Ocean, Night Sky and Pastel are created on your Mac with one click
- **Collages**: start from six templates, then drag, resize, rotate, round the corners and mix videos with GIFs
- **Web pages**: use an address or a local HTML file as a live wallpaper, each with its own Light or Dark look
- **Lock Screen**: any frame as a still picture, or an animated video on macOS 26 and later (experimental)
- **Every display**: one wallpaper for all displays or a different one for each, with Fill, Fit, Stretch or Center
- **Saves power**: in Low Power Mode or on battery, switches to the current frame, a chosen frame or your own photo, and pauses while the desktop is covered
- **Applies at login**: wallpapers come back in the background when you log in, without opening a window
- **Six languages, Light and Dark**: follows the system or your own choice

## Install

Download **[MotionWall.dmg](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg)**, open it and drag MotionWall into Applications.

Or paste this line into Terminal. Use the same line to update:

```bash
curl -fL https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.zip -o /tmp/MotionWall.zip && { pkill -x MotionWall; sleep 1; rm -rf /Applications/MotionWall.app; ditto -x -k /tmp/MotionWall.zip /Applications && open /Applications/MotionWall.app; }
```

> [!NOTE]
> MotionWall is not notarized by Apple. If you downloaded it with a browser, macOS blocks the first launch: open **System Settings > Privacy & Security** and click **Open Anyway**.

## Get started

1. Open **Library** and click a built-in wallpaper, or drop in your own files.
2. To make a collage, open **Collage**, pick a template and fill its places.
3. To apply wallpapers at every login, turn on **Settings > Apply automatically at login**.

### Animated Lock Screen

Needs macOS 26 or later.

1. Open **System Settings > Wallpaper** once, then download and select any Apple Aerial.
2. In MotionWall, open **Lock Screen**, choose **Animated (experimental)** and click **Apply**.
3. Press Control-Command-Q to lock the screen and see it.

> [!WARNING]
> This relies on a part of macOS that Apple does not document, so a system update may break it. Your settings are backed up first. Click **Restore Original System Wallpaper** before you delete the app.

## Good to know

- MKV and WebM videos are not supported.
- You cannot click or sign in to a web page wallpaper. On the Lock Screen, web pages work as still pictures only.
- All displays share one animated Lock Screen.
- This is an early version. The animated Lock Screen has been seen playing on macOS 27; on macOS 26 only loading has been confirmed.

<details>
<summary><b>How the Lock Screen works</b></summary>

macOS has no public API for a separate Lock Screen wallpaper: the Lock Screen shows the system wallpaper. MotionWall draws the desktop in its own window and changes the system wallpaper underneath, so the two can differ.

- **Still picture:** uses the public `setDesktopImageURL` API.
- **Animated:** converts the wallpaper to HEVC and registers it as a system Aerial, by editing files in `~/Library/Application Support/com.apple.wallpaper` and restarting `WallpaperAgent`. On macOS 27 it uses its own catalogue in `aerials/motionwall`, selected with two settings in `com.apple.wallpaper.aerial`. If the format is unfamiliar, nothing is written.
- Backups are kept in `~/Library/Application Support/MotionWall/Backups`.

</details>

## Build from source

Needs macOS 14 or later, and Xcode or the Command Line Tools (Swift 5.9 or later).

```bash
git clone https://github.com/Yucheng0208/MotionWall.git
cd MotionWall
Scripts/build-app.sh --install
```

This builds the app, copies it to Applications and opens it. `Scripts/build-dmg.sh` packs it into a disk image, and `swift test` runs the tests (needs the full Xcode).

To add a language, add a case in `Localization.swift`, a column in `Translations.swift` and the code in `Scripts/build-app.sh`.

## Credits and licence

The system wallpaper formats were understood with the help of public research by [AerialDrop](https://github.com/YapWH1208/AerialDrop), [Mural](https://github.com/da-the-dev/mural) and [Kumo](https://github.com/ItzSudhan/kumo). The code here was written anew.

Copyright (C) 2026 Yu-Cheng Chang. Released under the [GNU General Public License v3.0](LICENSE) (`GPL-3.0-only`): you may use, change and share it, but changed versions you distribute must be open source under the same licence.
