<p align="center"><img src="../Assets/hero/ms.webp" width="100%" alt="Pustaka MotionWall"></p>
<p align="center">Video, GIF, HEIC dinamik, halaman web dan kolaj anda sendiri, sebagai kertas dinding desktop dan Skrin Kunci.</p>
<p align="center">
<a href="https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall-Setup.exe"><img src="https://img.shields.io/badge/Muat%20turun-Windows-0a84ff?style=for-the-badge&amp;labelColor=1d1830" height="40" alt="Muat turun Windows"></a>
<a href="https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg"><img src="https://img.shields.io/badge/Muat%20turun-macOS-8b5cff?style=for-the-badge&amp;labelColor=1d1830&amp;logo=apple&amp;logoColor=white" height="40" alt="Muat turun macOS"></a>
<a href="https://github.com/Yucheng0208/MotionWall/releases/latest/download/motionwall.deb"><img src="https://img.shields.io/badge/Muat%20turun-Linux-ff5fa8?style=for-the-badge&amp;labelColor=1d1830&amp;logo=linux&amp;logoColor=white" height="40" alt="Muat turun Linux"></a>
</p>
<p align="center"><sub>macOS 14 atau lebih baharu · Windows 10 / 11 · Linux · Percuma dan sumber terbuka</sub></p>
<p align="center"><a href="../README.md">English</a> · <a href="README.zh-Hant.md">繁體中文（臺灣）</a> · <a href="README.zh-Hans.md">简体中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <b>Bahasa Melayu</b> · <a href="README.id.md">Bahasa Indonesia</a> · <a href="README.vi.md">Tiếng Việt</a> · <a href="README.th.md">ไทย</a></p>

<p align="center"><img src="../Assets/gallery.webp" width="100%" alt="Sepuluh kertas dinding terbina dalam, dicipta pada komputer anda dengan satu klik"><br><sub>Sepuluh kertas dinding terbina dalam, dicipta pada komputer anda dengan satu klik</sub></p>

## Ciri-ciri

<table>
<tr>
<td width="33%" valign="top"><b>Menyokong pelbagai format</b><br>Video MP4, MOV dan lain-lain, GIF, APNG, HEIC dinamik, JPEG dan PNG</td>
<td width="33%" valign="top"><b>Sepuluh kertas dinding terbina dalam</b><br>Aurora, Lautan, Langit Malam, Pastel, Galaksi, Malam Hujan, Salji, Kelip-kelip, Sakura dan Neon</td>
<td width="33%" valign="top"><b>Kolaj</b><br>Mulakan dengan enam templat, kemudian alih, ubah saiz, putar dan bulatkan bucu; video dan GIF boleh digabungkan</td>
</tr>
<tr>
<td width="33%" valign="top"><b>Halaman web</b><br>Alamat web atau fail HTML setempat sebagai kertas dinding langsung, dengan rupa cerah atau gelap bagi setiap halaman</td>
<td width="33%" valign="top"><b>Skrin Kunci</b><br>Mana-mana bingkai sebagai gambar pegun, atau video beranimasi pada macOS 26 dan lebih baharu (percubaan)</td>
<td width="33%" valign="top"><b>Setiap paparan</b><br>Satu untuk semua atau berbeza bagi setiap satu, dengan pilihan Penuhi, Muatkan, Regangkan atau Tengah</td>
</tr>
<tr>
<td width="33%" valign="top"><b>Menjimatkan kuasa</b><br>Bertukar kepada gambar pegun dalam mod jimat kuasa atau semasa menggunakan bateri, dan dijeda apabila desktop terlindung</td>
<td width="33%" valign="top"><b>Digunakan semasa log masuk</b><br>Kertas dinding dipasang di latar belakang tanpa membuka tetingkap</td>
<td width="33%" valign="top"><b>Mudah dibaca</b><br>Sembilan bahasa, Mod Cerah dan Mod Gelap, serta bar sisi dengan teks dan butang besar</td>
</tr>
</table>

## Platform

| | Sistem | Format video tambahan | Skrin Kunci |
| --- | --- | --- | --- |
| **macOS** | 14 atau lebih baharu, Apple silicon dan Intel | – | Gambar pegun; animasi pada macOS 26 dan lebih baharu (percubaan) |
| **Windows** | 10 atau 11, 64-bit | MKV, WebM | Gambar pegun |
| **Linux** | 64-bit, X11 atau XWayland | MKV, WebM | Gambar pegun pada GNOME, KDE Plasma, Cinnamon dan MATE |

## Pemasangan

Untuk mengemas kini kemudian, buka **Tetapan > Semak Kemas Kini** dalam MotionWall. Versi baharu hanya disemak apabila anda mengklik butang itu.

### Windows

Muat turun **[MotionWall-Setup.exe](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall-Setup.exe)** dan buka fail itu. Untuk menggunakannya tanpa pemasangan, gunakan [MotionWall-Windows.zip](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall-Windows.zip).

> [!NOTE]
> MotionWall tidak ditandatangani, jadi Windows SmartScreen mungkin menyekat pelancaran pertama: klik **More info**, kemudian **Run anyway**.

### macOS

Muat turun **[MotionWall.dmg](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg)**, buka fail itu dan seret MotionWall ke dalam folder Aplikasi.

Atau tampal baris ini dalam Terminal. Gunakan baris yang sama untuk mengemas kini:

```bash
curl -fL https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.zip -o /tmp/MotionWall.zip && { pkill -x MotionWall; sleep 1; rm -rf /Applications/MotionWall.app; ditto -x -k /tmp/MotionWall.zip /Applications && open /Applications/MotionWall.app; }
```

> [!NOTE]
> MotionWall tidak disahkan (notarized) oleh Apple. Jika anda memuat turunnya dengan pelayar, macOS akan menyekat pelancaran pertama: buka **System Settings > Privacy & Security** dan klik **Open Anyway**.

### Linux

Pada Ubuntu, Debian dan sistem yang berkaitan, tampal baris ini. Gunakan baris yang sama untuk mengemas kini:

```bash
curl -fL https://github.com/Yucheng0208/MotionWall/releases/latest/download/motionwall.deb -o /tmp/motionwall.deb && sudo apt install -y /tmp/motionwall.deb
```

Pada pengedaran lain, muat turun [MotionWall.AppImage](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.AppImage), benarkan fail itu dijalankan sebagai atur cara dan buka.

## Mula menggunakan

1. Buka **Pustaka** dan klik kertas dinding terbina dalam, atau lepaskan fail anda sendiri.
2. Untuk membuat kolaj, buka **Kolaj**, pilih templat dan isi ruangnya.
3. Untuk menggunakannya setiap kali log masuk, hidupkan **Tetapan > Guna secara automatik semasa log masuk**.

### Skrin Kunci beranimasi (macOS)

Memerlukan macOS 26 atau lebih baharu.

1. Buka **Tetapan Sistem > Kertas Dinding**, kemudian muat turun dan pilih mana-mana Aerial daripada Apple (sekali sahaja).
2. Dalam MotionWall, buka **Skrin Kunci**, pilih **Animasi (percubaan)** dan klik **Guna**.
3. Tekan Control-Command-Q untuk mengunci skrin dan melihatnya.

> [!WARNING]
> Ciri ini bergantung pada bahagian macOS yang tidak didokumenkan oleh Apple, jadi kemas kini sistem mungkin menjejaskannya. Tetapan anda disandarkan dahulu. Klik **Pulihkan Kertas Dinding Sistem Asal** sebelum memadamkan aplikasi.

## Perkara yang perlu diketahui

- Video MKV dan WebM boleh digunakan pada Windows dan Linux, tetapi tidak pada macOS.
- Anda tidak boleh mengklik atau mendaftar masuk pada kertas dinding halaman web. Pada Skrin Kunci, halaman web hanya boleh menjadi gambar pegun.
- Pada macOS, semua paparan berkongsi satu Skrin Kunci beranimasi. Ia telah disahkan bermain pada macOS 27; pada macOS 26, hanya pemuatan video yang telah disahkan.
- Versi Windows dan Linux masih baharu. Pada Linux, ikon sesetengah persekitaran desktop mungkin terlindung di belakang kertas dinding, dan Sway serta Hyprland tidak disokong.
- Jika bahasa sistem tidak disokong, MotionWall menggunakan bahasa Inggeris. Anda boleh memilih bahasa lain dalam Tetapan.

<details>
<summary><b>Cara Skrin Kunci berfungsi</b></summary>

macOS tidak mempunyai API awam untuk kertas dinding Skrin Kunci yang berasingan: Skrin Kunci memaparkan kertas dinding sistem. MotionWall melukis desktop dalam tetingkapnya sendiri dan menukar kertas dinding sistem di bawahnya, jadi kedua-duanya boleh berbeza.

- **Gambar pegun:** menggunakan API awam `setDesktopImageURL`.
- **Animasi:** menukar kertas dinding kepada HEVC dan mendaftarkannya sebagai Aerial sistem, dengan mengubah fail dalam `~/Library/Application Support/com.apple.wallpaper` dan memulakan semula `WallpaperAgent`. Pada macOS 27, ia menggunakan katalognya sendiri dalam `aerials/motionwall`, yang dipilih melalui dua tetapan dalam `com.apple.wallpaper.aerial`. Jika formatnya tidak dikenali, tiada apa-apa ditulis.
- Sandaran disimpan dalam `~/Library/Application Support/MotionWall/Backups`.

</details>

## Bina daripada kod sumber

Aplikasi macOS memerlukan macOS 14 atau lebih baharu, serta Xcode atau Command Line Tools (Swift 5.9 atau lebih baharu).

```bash
git clone https://github.com/Yucheng0208/MotionWall.git
cd MotionWall
Scripts/build-app.sh --install
```

Ini membina aplikasi, menyalinnya ke folder Aplikasi dan membukanya. `Scripts/build-dmg.sh` membungkusnya sebagai imej cakera, dan `swift test` menjalankan ujian (memerlukan Xcode penuh).

Aplikasi Windows dan Linux berada dalam `desktop` dan memerlukan Node.js 22 atau lebih baharu. `npm run dist` membina pemasang untuk sistem yang anda gunakan, dan `npm test` menjalankan ujian.

```bash
cd desktop
npm ci
npm start
```

Untuk menambah bahasa, tambah satu case dalam `Localization.swift`, satu lajur dalam `Translations.swift` dan kod bahasa dalam `Scripts/build-app.sh`. Kemudian jalankan `npm run strings` dalam `desktop` dan tambah teks khususnya dalam `desktop/src/shared/i18n.js`.

## Penghargaan dan lesen

Format kertas dinding sistem difahami dengan bantuan kajian awam oleh [AerialDrop](https://github.com/YapWH1208/AerialDrop), [Mural](https://github.com/da-the-dev/mural) dan [Kumo](https://github.com/ItzSudhan/kumo). Kod di sini ditulis semula sepenuhnya.

Copyright (C) 2026 Yu-Cheng Chang. Dikeluarkan di bawah [GNU General Public License v3.0](../LICENSE) (`GPL-3.0-only`): anda boleh menggunakan, mengubah dan berkongsinya, tetapi versi ubah suai yang diedarkan mesti dibuka kod sumbernya di bawah lesen yang sama.
