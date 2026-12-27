<p align="center"><img src="../Assets/logo.png" width="128" alt="MotionWall"></p>
<h1 align="center">MotionWall</h1>
<p align="center"><b>Macのデスクトップに、動きを。</b><br>ビデオ、GIF、ダイナミックHEIC、Webページ、自作のコラージュを、デスクトップとロック画面の壁紙に。</p>
<p align="center"><a href="../README.md">English</a> · <a href="README.zh-Hant.md">繁體中文（臺灣）</a> · <a href="README.zh-Hans.md">简体中文</a> · <b>日本語</b> · <a href="README.ko.md">한국어</a> · <a href="README.ms.md">Bahasa Melayu</a></p>
<p align="center"><a href="https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg"><b>macOS版をダウンロード</b></a><br><sub>macOS 14以降 · AppleシリコンとIntelに対応 · 無料のオープンソース</sub></p>
<p align="center"><img src="../Assets/screenshots/ja.png" width="760" alt="MotionWallのライブラリ"></p>

## 主な機能

- **幅広い形式に対応**：macOSで再生できるビデオ（MP4、MOVなど）、GIF、APNG、ダイナミックHEIC、JPEG、PNG
- **内蔵の動く壁紙**：オーロラ、海、星空、パステルを、クリックするだけでMac上に作成して適用
- **コラージュ**：6種類のテンプレートから始めて、移動、拡大/縮小、回転、角の丸みを自由に調整。ビデオとGIFの組み合わせも可能
- **Webページ**：WebアドレスやローカルのHTMLファイルを動く壁紙に。ライト/ダークはページごとに選択可能
- **ロック画面**：好きなフレームを静止画として表示。macOS 26以降では動画も再生（試験的）
- **複数のディスプレイ**：全画面で共通の壁紙も、ディスプレイごとに別の壁紙も設定可能。画面いっぱい、全体を表示、引き伸ばし、中央から選択
- **省電力**：低電力モードやバッテリー使用時は、現在のフレーム、指定したフレーム、カスタム写真のいずれかに切り替え。デスクトップが隠れている間は一時停止
- **ログイン時に自動で適用**：ウインドウを開かず、バックグラウンドで壁紙を適用
- **6言語、ライト/ダークモード**：システムに合わせることも、自分で選ぶことも可能

## インストール

**[MotionWall.dmg](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg)** をダウンロードして開き、MotionWallを「アプリケーション」にドラッグします。

または、次の1行を「ターミナル」に貼り付けます。アップデートも同じ1行でできます。

```bash
curl -fL https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.zip -o /tmp/MotionWall.zip && { pkill -x MotionWall; sleep 1; rm -rf /Applications/MotionWall.app; ditto -x -k /tmp/MotionWall.zip /Applications && open /Applications/MotionWall.app; }
```

> [!NOTE]
> MotionWallはAppleの公証を受けていません。ブラウザでダウンロードした場合、初回の起動がmacOSにブロックされます。「**システム設定 > プライバシーとセキュリティ**」で「**このまま開く**」をクリックしてください。

## 使い方

1. 「**ライブラリ**」で内蔵の壁紙をクリックするか、自分のファイルをドロップします。
2. コラージュを作るには、「**コラージュ**」でテンプレートを選び、枠に素材を入れます。
3. ログインのたびに適用するには、「**設定 > ログイン時に自動で適用**」をオンにします。

### 動くロック画面

macOS 26以降が必要です。

1. 「**システム設定 > 壁紙**」で、AppleのAerialをどれか1つダウンロードして選択します（最初の1回だけ）。
2. MotionWallの「**ロック画面**」で「**動画（試験的）**」を選び、「**適用**」をクリックします。
3. Control-Command-Qで画面をロックすると確認できます。

> [!WARNING]
> Appleが公開していない仕組みを使っているため、macOSのアップデートで動かなくなる可能性があります。変更前に設定をバックアップします。アプリを削除する前に「**元のシステム壁紙に戻す**」をクリックしてください。

## ご利用の前に

- MKVとWebMのビデオには対応していません。
- Webページの壁紙は、クリックやサインインができません。ロック画面では静止画としてのみ使えます。
- 動くロック画面は、すべてのディスプレイで共通です。
- 現在は初期バージョンです。動くロック画面は、macOS 27で再生を確認済みです。macOS 26ではビデオの読み込みまで確認しています。

<details>
<summary><b>ロック画面の仕組み</b></summary>

macOSにはロック画面だけの壁紙を設定する公開APIがなく、ロック画面にはシステムの壁紙が表示されます。MotionWallはデスクトップを自身のウインドウに描画し、その下のシステム壁紙を変更するため、別々の画像にできます。

- **静止画：** 公開APIの `setDesktopImageURL` を使います。
- **動画：** 壁紙をHEVCに変換し、システムのAerialとして登録します。その際、`~/Library/Application Support/com.apple.wallpaper` 内のファイルを変更し、`WallpaperAgent` を再起動します。macOS 27では `aerials/motionwall` に置いた独自のカタログを使い、`com.apple.wallpaper.aerial` の2つの設定で指定します。形式が想定と異なる場合は、何も書き込みません。
- バックアップは `~/Library/Application Support/MotionWall/Backups` に保存されます。

</details>

## ソースからビルド

macOS 14以降と、XcodeまたはCommand Line Tools（Swift 5.9以降）が必要です。

```bash
git clone https://github.com/Yucheng0208/MotionWall.git
cd MotionWall
Scripts/build-app.sh --install
```

アプリをビルドし、「アプリケーション」にコピーして開きます。`Scripts/build-dmg.sh` でディスクイメージを作成し、`swift test` でテストを実行できます（Xcode本体が必要）。

言語を追加するには、`Localization.swift` にcaseを、`Translations.swift` に列を、`Scripts/build-app.sh` に言語コードを追加してください。

## 謝辞とライセンス

システム壁紙のファイル形式については、[AerialDrop](https://github.com/YapWH1208/AerialDrop)、[Mural](https://github.com/da-the-dev/mural)、[Kumo](https://github.com/ItzSudhan/kumo) の公開されている調査を参考にしました。コードは新たに書いたものです。

Copyright (C) 2026 Yu-Cheng Chang. [GNU General Public License v3.0](../LICENSE)（`GPL-3.0-only`）で公開しています。自由に使用、変更、配布できますが、変更版を配布する場合は、同じライセンスでソースコードを公開する必要があります。
