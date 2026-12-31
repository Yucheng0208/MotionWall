<p align="center"><img src="../Assets/hero/id.webp" width="100%" alt="Pustaka MotionWall"></p>
<p align="center">Video, GIF, HEIC dinamis, halaman web, dan kolase buatan Anda, sebagai wallpaper desktop dan Layar Terkunci.</p>
<p align="center">
<a href="https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall-Setup.exe"><img src="https://img.shields.io/badge/Unduh-Windows-0a84ff?style=for-the-badge&amp;labelColor=1d1830" height="40" alt="Unduh Windows"></a>
<a href="https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg"><img src="https://img.shields.io/badge/Unduh-macOS-8b5cff?style=for-the-badge&amp;labelColor=1d1830&amp;logo=apple&amp;logoColor=white" height="40" alt="Unduh macOS"></a>
<a href="https://github.com/Yucheng0208/MotionWall/releases/latest/download/motionwall.deb"><img src="https://img.shields.io/badge/Unduh-Linux-ff5fa8?style=for-the-badge&amp;labelColor=1d1830&amp;logo=linux&amp;logoColor=white" height="40" alt="Unduh Linux"></a>
</p>
<p align="center"><sub>macOS 14 atau lebih baru · Windows 10 / 11 · Linux · Gratis dan sumber terbuka</sub></p>
<p align="center"><a href="../README.md">English</a> · <a href="README.zh-Hant.md">繁體中文（臺灣）</a> · <a href="README.zh-Hans.md">简体中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.ms.md">Bahasa Melayu</a> · <b>Bahasa Indonesia</b> · <a href="README.vi.md">Tiếng Việt</a> · <a href="README.th.md">ไทย</a></p>

<p align="center"><img src="../Assets/gallery.webp" width="100%" alt="Sepuluh wallpaper bawaan, dibuat di komputer Anda dengan satu klik"><br><sub>Sepuluh wallpaper bawaan, dibuat di komputer Anda dengan satu klik</sub></p>

## Fitur

<table>
<tr>
<td width="33%" valign="top"><b>Memutar hampir semua format</b><br>Video MP4, MOV, dan lainnya, GIF, APNG, HEIC dinamis, JPEG, dan PNG</td>
<td width="33%" valign="top"><b>Sepuluh wallpaper bawaan</b><br>Aurora, Lautan, Langit Malam, Pastel, Galaksi, Malam Hujan, Salju, Kunang-kunang, Sakura, dan Neon</td>
<td width="33%" valign="top"><b>Kolase</b><br>Mulai dari enam templat, lalu geser, ubah ukuran, putar, dan bulatkan sudutnya; video dan GIF dapat digabungkan</td>
</tr>
<tr>
<td width="33%" valign="top"><b>Halaman web</b><br>Alamat web atau file HTML lokal sebagai wallpaper hidup, dengan tampilan terang atau gelap untuk setiap halaman</td>
<td width="33%" valign="top"><b>Layar Terkunci</b><br>Bingkai mana pun sebagai gambar diam, atau video animasi di macOS 26 dan lebih baru (eksperimental)</td>
<td width="33%" valign="top"><b>Setiap layar</b><br>Satu wallpaper untuk semua atau berbeda untuk setiap layar, dengan pilihan Penuhi, Paskan, Regangkan, atau Tengah</td>
</tr>
<tr>
<td width="33%" valign="top"><b>Hemat daya</b><br>Menampilkan gambar diam dalam mode hemat daya atau saat memakai baterai, dan dijeda saat desktop tertutup</td>
<td width="33%" valign="top"><b>Diterapkan saat login</b><br>Wallpaper kembali di latar belakang tanpa membuka jendela</td>
<td width="33%" valign="top"><b>Mudah dibaca</b><br>Sembilan bahasa, mode terang dan gelap, serta bilah samping dengan teks dan tombol besar</td>
</tr>
</table>

## Platform

| | Sistem | Format video tambahan | Layar Terkunci |
| --- | --- | --- | --- |
| **macOS** | 14 atau lebih baru, Apple silicon dan Intel | – | Gambar diam; animasi di macOS 26 dan lebih baru (eksperimental) |
| **Windows** | 10 atau 11, 64-bit | MKV, WebM | Gambar diam |
| **Linux** | 64-bit, X11 atau XWayland | MKV, WebM | Gambar diam di GNOME, KDE Plasma, Cinnamon, dan MATE |

## Instalasi

Untuk memperbarui nanti, buka **Pengaturan > Periksa Pembaruan** di MotionWall. Versi baru hanya diperiksa saat Anda mengklik tombolnya.

### Windows

Unduh **[MotionWall-Setup.exe](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall-Setup.exe)** lalu buka. Untuk memakainya tanpa instalasi, gunakan [MotionWall-Windows.zip](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall-Windows.zip).

> [!NOTE]
> MotionWall tidak ditandatangani, sehingga Windows SmartScreen mungkin mencegah peluncuran pertama: klik **Info selengkapnya**, lalu **Tetap jalankan**.

### macOS

Unduh **[MotionWall.dmg](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg)**, buka, lalu seret MotionWall ke folder Aplikasi.

Atau tempelkan baris ini di Terminal. Gunakan baris yang sama untuk memperbarui:

```bash
curl -fL https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.zip -o /tmp/MotionWall.zip && { pkill -x MotionWall; sleep 1; rm -rf /Applications/MotionWall.app; ditto -x -k /tmp/MotionWall.zip /Applications && open /Applications/MotionWall.app; }
```

> [!NOTE]
> MotionWall tidak dinotarisasi oleh Apple. Jika Anda mengunduhnya dengan browser, macOS akan memblokir peluncuran pertama: buka **Pengaturan Sistem > Privasi & Keamanan**, lalu klik **Tetap Buka**.

### Linux

Di Ubuntu, Debian, dan sistem turunannya, tempelkan baris ini. Gunakan baris yang sama untuk memperbarui:

```bash
curl -fL https://github.com/Yucheng0208/MotionWall/releases/latest/download/motionwall.deb -o /tmp/motionwall.deb && sudo apt install -y /tmp/motionwall.deb
```

Di distribusi lain, unduh [MotionWall.AppImage](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.AppImage), izinkan file itu dijalankan sebagai program, lalu buka.

## Mulai menggunakan

1. Buka **Pustaka** dan klik salah satu wallpaper bawaan, atau seret file Anda sendiri ke sana.
2. Untuk membuat kolase, buka **Kolase**, pilih templat, dan isi tempatnya.
3. Agar diterapkan setiap kali login, aktifkan **Pengaturan > Terapkan otomatis saat login**.

### Layar Terkunci beranimasi (macOS)

Memerlukan macOS 26 atau lebih baru.

1. Buka **Pengaturan Sistem > Wallpaper**, lalu unduh dan pilih salah satu Aerial dari Apple (cukup sekali).
2. Di MotionWall, buka **Layar Terkunci**, pilih **Animasi (eksperimental)**, lalu klik **Terapkan**.
3. Tekan Control-Command-Q untuk mengunci layar dan melihatnya.

> [!WARNING]
> Fitur ini bergantung pada bagian macOS yang tidak didokumentasikan Apple, sehingga pembaruan sistem dapat merusaknya. Pengaturan Anda dicadangkan lebih dulu. Klik **Pulihkan Wallpaper Sistem Asli** sebelum menghapus aplikasi.

## Yang perlu diketahui

- Video MKV dan WebM dapat dipakai di Windows dan Linux, tetapi tidak di macOS.
- Wallpaper halaman web tidak dapat diklik atau dipakai untuk masuk ke akun. Di Layar Terkunci, halaman web hanya dapat menjadi gambar diam.
- Di macOS, semua layar berbagi satu Layar Terkunci beranimasi. Fitur ini sudah terlihat berputar di macOS 27; di macOS 26 baru pemuatan videonya yang dipastikan.
- Versi Windows dan Linux masih baru. Di Linux, ikon pada sebagian lingkungan desktop mungkin tertutup wallpaper, dan Sway serta Hyprland tidak didukung.
- Jika bahasa sistem tidak didukung, MotionWall memakai bahasa Inggris. Anda dapat memilih bahasa lain di Pengaturan.

<details>
<summary><b>Cara kerja Layar Terkunci di macOS</b></summary>

macOS tidak memiliki API publik untuk wallpaper Layar Terkunci yang terpisah: Layar Terkunci menampilkan wallpaper sistem. MotionWall menggambar desktop di jendelanya sendiri dan mengganti wallpaper sistem di bawahnya, sehingga keduanya dapat berbeda.

- **Gambar diam:** memakai API publik `setDesktopImageURL`.
- **Animasi:** mengubah wallpaper menjadi HEVC dan mendaftarkannya sebagai Aerial sistem, dengan mengubah file di `~/Library/Application Support/com.apple.wallpaper` dan memulai ulang `WallpaperAgent`. Di macOS 27, MotionWall memakai katalognya sendiri di `aerials/motionwall`, yang dipilih melalui dua pengaturan di `com.apple.wallpaper.aerial`. Jika formatnya tidak dikenali, tidak ada yang ditulis.
- Cadangan disimpan di `~/Library/Application Support/MotionWall/Backups`.

</details>

## Membangun dari kode sumber

Aplikasi macOS memerlukan macOS 14 atau lebih baru, serta Xcode atau Command Line Tools (Swift 5.9 atau lebih baru).

```bash
git clone https://github.com/Yucheng0208/MotionWall.git
cd MotionWall
Scripts/build-app.sh --install
```

Perintah ini membangun aplikasi, menyalinnya ke folder Aplikasi, dan membukanya. `Scripts/build-dmg.sh` mengemasnya menjadi disk image, dan `swift test` menjalankan pengujian (memerlukan Xcode lengkap).

Aplikasi Windows dan Linux ada di `desktop` dan memerlukan Node.js 22 atau lebih baru. `npm run dist` membuat pemasang untuk sistem yang sedang dipakai, dan `npm test` menjalankan pengujian.

```bash
cd desktop
npm ci
npm start
```

Untuk menambah bahasa, tambahkan satu case di `Localization.swift`, satu kolom di `Translations.swift`, dan kode bahasa di `Scripts/build-app.sh`. Lalu jalankan `npm run strings` di `desktop` dan tambahkan teks khususnya di `desktop/src/shared/i18n.js`.

## Kredit dan lisensi

Format wallpaper sistem dipahami dengan bantuan riset publik oleh [AerialDrop](https://github.com/YapWH1208/AerialDrop), [Mural](https://github.com/da-the-dev/mural), dan [Kumo](https://github.com/ItzSudhan/kumo). Kode di sini ditulis dari awal.

Copyright (C) 2026 Yu-Cheng Chang. Dirilis di bawah [GNU General Public License v3.0](../LICENSE) (`GPL-3.0-only`): Anda boleh memakai, mengubah, dan membagikannya, tetapi versi yang diubah dan disebarkan harus bersumber terbuka dengan lisensi yang sama.
