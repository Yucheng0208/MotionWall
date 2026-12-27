<p align="center"><img src="../Assets/logo.png" width="128" alt="MotionWall"></p>
<h1 align="center">MotionWall</h1>
<p align="center"><b>Hidupkan desktop Mac anda.</b><br>Video, GIF, HEIC dinamik, halaman web dan kolaj anda sendiri, sebagai kertas dinding desktop dan Skrin Kunci.</p>
<p align="center"><a href="../README.md">English</a> · <a href="README.zh-Hant.md">繁體中文（臺灣）</a> · <a href="README.zh-Hans.md">简体中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <b>Bahasa Melayu</b></p>
<p align="center"><a href="https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg"><b>Muat turun untuk macOS</b></a><br><sub>macOS 14 atau lebih baharu · Apple silicon dan Intel · Percuma dan sumber terbuka</sub></p>
<p align="center"><img src="../Assets/screenshots/ms.png" width="760" alt="Pustaka MotionWall"></p>

## Ciri-ciri

- **Menyokong pelbagai format**: video yang boleh dimainkan oleh macOS (MP4, MOV dan lain-lain), GIF, APNG, HEIC dinamik, JPEG dan PNG
- **Kertas dinding terbina dalam**: Aurora, Lautan, Langit Malam dan Pastel dicipta pada Mac anda dengan satu klik
- **Kolaj**: mulakan dengan enam templat, kemudian alih, ubah saiz, putar dan bulatkan bucu; video dan GIF boleh digabungkan
- **Halaman web**: gunakan alamat web atau fail HTML setempat sebagai kertas dinding langsung, dengan rupa cerah atau gelap bagi setiap halaman
- **Skrin Kunci**: mana-mana bingkai sebagai gambar pegun, atau video beranimasi pada macOS 26 dan lebih baharu (percubaan)
- **Setiap paparan**: satu kertas dinding untuk semua paparan atau berbeza bagi setiap satu, dengan pilihan Penuhi, Muatkan, Regangkan atau Tengah
- **Menjimatkan kuasa**: dalam Mod Kuasa Rendah atau semasa menggunakan bateri, bertukar kepada bingkai semasa, bingkai pilihan atau foto anda; dijeda apabila desktop terlindung
- **Digunakan semasa log masuk**: kertas dinding dipasang di latar belakang tanpa membuka tetingkap
- **Enam bahasa, Mod Cerah dan Mod Gelap**: ikut sistem atau pilihan anda sendiri

## Pemasangan

Muat turun **[MotionWall.dmg](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg)**, buka fail itu dan seret MotionWall ke dalam folder Aplikasi.

Atau tampal baris ini dalam Terminal. Gunakan baris yang sama untuk mengemas kini:

```bash
curl -fL https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.zip -o /tmp/MotionWall.zip && { pkill -x MotionWall; sleep 1; rm -rf /Applications/MotionWall.app; ditto -x -k /tmp/MotionWall.zip /Applications && open /Applications/MotionWall.app; }
```

> [!NOTE]
> MotionWall tidak disahkan (notarized) oleh Apple. Jika anda memuat turunnya dengan pelayar, macOS akan menyekat pelancaran pertama: buka **System Settings > Privacy & Security** dan klik **Open Anyway**.

## Mula menggunakan

1. Buka **Pustaka** dan klik kertas dinding terbina dalam, atau lepaskan fail anda sendiri.
2. Untuk membuat kolaj, buka **Kolaj**, pilih templat dan isi ruangnya.
3. Untuk menggunakannya setiap kali log masuk, hidupkan **Tetapan > Guna secara automatik semasa log masuk**.

### Skrin Kunci beranimasi

Memerlukan macOS 26 atau lebih baharu.

1. Buka **Tetapan Sistem > Kertas Dinding**, kemudian muat turun dan pilih mana-mana Aerial daripada Apple (sekali sahaja).
2. Dalam MotionWall, buka **Skrin Kunci**, pilih **Animasi (percubaan)** dan klik **Guna**.
3. Tekan Control-Command-Q untuk mengunci skrin dan melihatnya.

> [!WARNING]
> Ciri ini bergantung pada bahagian macOS yang tidak didokumenkan oleh Apple, jadi kemas kini sistem mungkin menjejaskannya. Tetapan anda disandarkan dahulu. Klik **Pulihkan Kertas Dinding Sistem Asal** sebelum memadamkan aplikasi.

## Perkara yang perlu diketahui

- Video MKV dan WebM tidak disokong.
- Anda tidak boleh mengklik atau mendaftar masuk pada kertas dinding halaman web. Pada Skrin Kunci, halaman web hanya boleh menjadi gambar pegun.
- Semua paparan berkongsi satu Skrin Kunci beranimasi.
- Ini versi awal. Skrin Kunci beranimasi telah disahkan bermain pada macOS 27; pada macOS 26, hanya pemuatan video yang telah disahkan.

<details>
<summary><b>Cara Skrin Kunci berfungsi</b></summary>

macOS tidak mempunyai API awam untuk kertas dinding Skrin Kunci yang berasingan: Skrin Kunci memaparkan kertas dinding sistem. MotionWall melukis desktop dalam tetingkapnya sendiri dan menukar kertas dinding sistem di bawahnya, jadi kedua-duanya boleh berbeza.

- **Gambar pegun:** menggunakan API awam `setDesktopImageURL`.
- **Animasi:** menukar kertas dinding kepada HEVC dan mendaftarkannya sebagai Aerial sistem, dengan mengubah fail dalam `~/Library/Application Support/com.apple.wallpaper` dan memulakan semula `WallpaperAgent`. Pada macOS 27, ia menggunakan katalognya sendiri dalam `aerials/motionwall`, yang dipilih melalui dua tetapan dalam `com.apple.wallpaper.aerial`. Jika formatnya tidak dikenali, tiada apa-apa ditulis.
- Sandaran disimpan dalam `~/Library/Application Support/MotionWall/Backups`.

</details>

## Bina daripada kod sumber

Memerlukan macOS 14 atau lebih baharu, serta Xcode atau Command Line Tools (Swift 5.9 atau lebih baharu).

```bash
git clone https://github.com/Yucheng0208/MotionWall.git
cd MotionWall
Scripts/build-app.sh --install
```

Ini membina aplikasi, menyalinnya ke folder Aplikasi dan membukanya. `Scripts/build-dmg.sh` membungkusnya sebagai imej cakera, dan `swift test` menjalankan ujian (memerlukan Xcode penuh).

Untuk menambah bahasa, tambah satu case dalam `Localization.swift`, satu lajur dalam `Translations.swift` dan kod bahasa dalam `Scripts/build-app.sh`.

## Penghargaan dan lesen

Format kertas dinding sistem difahami dengan bantuan kajian awam oleh [AerialDrop](https://github.com/YapWH1208/AerialDrop), [Mural](https://github.com/da-the-dev/mural) dan [Kumo](https://github.com/ItzSudhan/kumo). Kod di sini ditulis semula sepenuhnya.

Copyright (C) 2026 Yu-Cheng Chang. Dikeluarkan di bawah [GNU General Public License v3.0](../LICENSE) (`GPL-3.0-only`): anda boleh menggunakan, mengubah dan berkongsinya, tetapi versi ubah suai yang diedarkan mesti dibuka kod sumbernya di bawah lesen yang sama.
