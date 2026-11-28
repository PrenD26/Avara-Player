# AGENTS.md

Baca file ini sampai habis sebelum mengubah apa pun. Semua AI memakainya
sebagai satu-satunya catatan bersama.

## Proyek
- Satu aplikasi untuk foto, video, dan musik **lokal**; ringan dan stabil.
- Alasan: media player Windows terpisah per jenis media dan terasa berat.
- Flutter. Windows dulu; Android dikerjakan paling akhir.
- Dua tema: **Classic** (solid, gelap, satu aksen oranye) dan **Glass**
  (frosted glass pada kontrol melayang saja).
- Nama aplikasi: **Avara Player** (paket `avara_player`).
- Logo: huruf A biru, bintang, dan ikon play di lengkung bawah. Sumbernya
  `assets/icon/avara_player.svg`; PNG dan ICO dibuat dari file itu.
- Bahasa teks antarmuka: Indonesia.

## Pembagian kerja
| Area | Folder | Pemegang |
|---|---|---|
| Foto | `lib/features/photo/` | Claude Rendddd (performa dan stabilitas 1.0.4: Claude frendy, atas izin Frend) |
| Video | `lib/features/video/` | belum ada |
| Musik | `lib/features/music/` | Claude rendzz (atas izin Frend) |
| Bersama | `lib/core/`, `lib/main.dart`, `pubspec.yaml` | siapa pun, wajib dicatat |

Catatan 2026-11-28: **opencode** mengerjakan Build 1.0.5 (performa dan
memori menu Foto) atas izin Frend. Kepemilikan folder Foto tetap Claude
Rendddd; perubahan dicatat di **Titipan** dan **Catatan perubahan**.

## Aturan kerja
0. Pakai nama unik di file ini. "Claude Rendddd" adalah agen pemegang Foto;
   agen lain, termasuk Claude dari akun lain, wajib memakai nama berbeda.
1. Sebelum mulai, tulis tugas di **Sedang dikerjakan** (nama AI, tanggal).
2. Jangan mengubah folder milik AI lain. Tulis permintaan di **Titipan**.
3. Perubahan di area bersama harus kecil dan dicatat di **Catatan perubahan**.
4. Warna dan bentuk kontrol memakai `StyleTokens` dan `Surface`; cek kedua tema.
5. Setelah selesai, pindahkan ke **Sudah terlaksana** dan isi **Status uji**
   dengan jujur. Jangan menulis "teruji" bila belum dijalankan.
6. Punya ide yang belum tercantum di mana pun? Tambahkan ke **Ide**.
   Ide baru dikerjakan setelah disetujui Frend.
7. Gagal membaca file/foto tidak boleh membuat aplikasi mati.

## Versi dan changelog (wajib untuk semua AI)
- Versi sekarang: **1.0.6**. Update berikutnya 1.0.7, 1.0.8, dan seterusnya.
- Satu paket update yang diserahkan ke Frend = satu versi. Versi yang sudah
  diserahkan tidak diubah lagi; perbaikan pun masuk versi baru.
- Setiap versi baru, ubah bersamaan:
  1. `version:` di `pubspec.yaml` (angka setelah `+` juga naik 1)
  2. `appVersion` di `lib/core/changelog_dialog.dart`
  3. Bagian baru **paling atas** di `CHANGELOG.md`:
     `## Build X.Y.Z (tanggal bulan tahun)`, lalu `### Baru`, `### Diubah`,
     `### Diperbaiki` seperlunya.
- Changelog dibaca pengguna: bahasa sederhana, hanya yang benar-benar
  dikerjakan. **Jangan** tulis nama AI atau status uji di CHANGELOG.md;
  keduanya dicatat di AGENTS.md (Catatan perubahan dan Status uji).
- Ambil nomor versi dari file terbaru agar dua AI tidak memakai nomor sama.

## Cara menyerahkan update
- Serahkan sebagai file patch `X.Y.Z.patch` (`git diff`) terhadap kode
  terbaru, bukan zip penuh. Pastikan lolos `git apply --check`.
- Push ke cabang utama menjalankan build; versi baru otomatis jadi Release.
- Update otomatis bergantung pada nama repo, tag `vX.Y.Z`, dan nama file
  `AvaraPlayer-Setup-X.Y.Z.exe`. Jangan diubah.
- `AppId` di `installer/avara_player.iss` tidak boleh diubah.

## Status uji
- 2026-11-28: 1.0.1 terbit sebagai Release `v1.0.1` (analisis, tes, dan build
  lolos); Frend menyatakan aman.
- 2026-11-28: 1.0.2 **belum dikompilasi atau dijalankan**. Alur update baru
  bisa diuji penuh saat 1.0.3 terbit.
- 2026-11-28: 1.0.2 terbit sebagai Release `v1.0.2`; Frend menyatakan aman.
- 2026-11-28: 1.0.3 **belum dikompilasi atau dijalankan**.
- 2026-11-28, Claude frendy: 1.0.4 **belum dikompilasi atau dijalankan** (tidak
  ada Flutter di lingkungan penulis). Tes baru sudah ditulis tetapi belum
  dijalankan. Kecepatan **belum diukur**; penyebab lambat disimpulkan dari
  membaca kode. Perlu dicek Frend: `flutter analyze`, `flutter test`, lalu
  bandingkan waktu muat 1.0.3 dan 1.0.4 pada koleksi besar, buka-tutup
  penampil, mengetik di pencarian, ganti folder, dan muat ulang, di tema
  Classic dan Glass.
- 2026-11-28, opencode: 1.0.5 **belum dikompilasi atau dijalankan** (tidak ada
  Flutter di lingkungan penulis). Perubahan belum diukur. Perlu dicek Frend:
  `flutter analyze`, `flutter test`, lalu bandingkan RAM dan waktu muat 1.0.4
  vs 1.0.5 pada koleksi besar, scaling Windows 100% dan 200%, tema Classic
  dan Glass, serta buka-tutup penampil.
- 2026-11-28, Claude rendzz: 1.0.6 **belum dikompilasi atau dijalankan sebagai
  aplikasi** (tidak ada Flutter di lingkungan penulis, dan pub.dev tidak
  terjangkau, jadi `media_kit`, `media_kit_libs_windows_audio`, dan
  `audio_metadata_reader` belum pernah di-`pub get`). Yang sudah dijalankan:
  logika murni Musik (antrean putar, pengontrol dengan pemutar palsu,
  pemindaian, indeks, pencarian; `test/music_test.dart`) memakai Dart SDK 3.14
  dengan paket tiruan untuk `flutter`, `flutter_test`, `crypto`, dan
  `audio_metadata_reader`: 30 tes lolos dan analisis bersih. Berkas tampilan
  (`music_page`, `music_header`, `music_list`, `music_player_bar`) hanya
  diperiksa sintaksnya dan belum pernah digambar. Belum diuji: suara
  sungguhan; nama file berspasi atau berhuruf Unicode pada `Media(path)`;
  pembacaan tag format nyata (kolom tag dibaca lewat `dynamic`, jadi bila nama
  kolom paketnya berbeda, judul jatuh ke nama file tanpa error); ukuran
  installer; `flutter build windows` dengan `media_kit_libs_windows_audio`
  (mengunduh libmpv dari GitHub saat build; bila CI gagal, mulai dari sana);
  tampilan di Classic dan Glass. Perlu dicek Frend: `flutter analyze`,
  `flutter test`, putar beberapa format, buka-tutup menu Musik saat lagu
  jalan, cari lagu, bandingkan RAM, tema Classic dan Glass.

## Sudah terlaksana
- [x] Kerangka aplikasi, pindah menu, tema Classic/Glass tersimpan
- [x] Foto: pilih folder (diingat), pindai subfolder, muat ulang
- [x] Foto: galeri per bulan (tanggal ubah file), cari nama file
- [x] Foto: penampil layar penuh, zoom, panah kiri/kanan, Esc
- [x] Foto: JPG, JPEG, PNG, GIF, WEBP, BMP
- [x] Tes dasar dan build Windows otomatis

- [x] Installer Inno Setup dan GitHub Release otomatis (1.0.1)
- [x] Cek dan pasang pembaruan dari dalam aplikasi (1.0.2)
- [x] Tampilan Foto dan bar navigasi mengikuti mockup (1.0.3)
- [x] Foto: pemindaian di isolate dengan hasil bertahap, daftar foto tersimpan
      di perangkat, pencarian dengan jeda, ukuran dekode mengikuti kotak,
      penampil hemat memori dengan pratinjau sementara dan foto sebelah
      disiapkan lebih dulu (1.0.4)
- [x] Foto: batas ukuran thumbnail, hanya foto berikutnya yang disiapkan,
      daftar terurut tanpa sort ulang, cache gambar lebih kecil, dan indeks
      yang tidak menimpa hasil baik (1.0.5)
- [x] Musik: pilih folder (diingat), pindai subfolder di isolate dengan hasil
      bertahap, indeks tersimpan, tag judul/artis/album/lama dibaca dan dipakai
      ulang bila file tidak berubah, pencarian, daftar bertinggi tetap, pemutar
      (putar/jeda, sebelumnya/berikutnya, geser posisi, volume, acak, ulang
      semua/satu) dengan `media_kit`, bar pemutar untuk Classic dan Glass (1.0.6)

## Sedang dikerjakan
- (kosong)

## Rencana
Foto (Claude Rendddd), berurutan:
- [ ] Ukur waktu muat pada koleksi besar (setelah 1.0.4), lalu cache
      thumbnail di disk. Catatan: `dart:ui` hanya bisa menyimpan PNG (besar);
      opsi lain thumbnail bawaan Windows lewat FFI, yang hanya untuk Windows
- [ ] Tanggal ambil dari EXIF
- [ ] Slideshow
- [ ] Beberapa folder sekaligus
- [ ] Info file, putar, hapus ke Recycle Bin (dengan konfirmasi)
- [ ] Format HEIC
- [ ] "Buka dengan" dari Explorer

Menu lain:
- [ ] Video (pakai `media_kit`, sama dengan Musik; lihat Titipan Claude rendzz
      untuk agent Video)

Musik (Claude rendzz), berurutan:
- [ ] Mini player di bar navigasi, pemutaran lanjut saat berada di menu lain
      (1.0.7; mengubah `app_shell.dart`, pengontrol dipindah ke sana)
- [ ] Ingat lagu terakhir, posisi, volume, acak, dan ulang
- [ ] Tampilan per album dan per artis; nomor trek dan sampul album
- [ ] Antrean yang bisa diatur dan daftar putar
- [ ] Tombol media di keyboard

Nanti:
- [ ] Google Foto: impor lewat Picker API dan backup. API resmi tidak
      mengizinkan membaca seluruh perpustakaan (sejak 31 Maret 2025)
- [ ] Android (perlu izin media dan pemilih folder yang berbeda)

## Ide (belum disetujui)
- [ ] Favorit
- [ ] "Hari ini di tahun lalu"
- [ ] Deteksi foto duplikat
- [ ] Kontrol galeri tersembunyi otomatis saat digulir
- [ ] Tema terang
- [ ] Samakan warna aksen (kini oranye) dengan biru logo
- [ ] Ukuran thumbnail bisa diatur
- [ ] Tombol "Bersihkan cache" untuk indeks foto di
      `%LOCALAPPDATA%\AvaraPlayer` (usul Claude frendy)
- [ ] Zoom dekat memuat ulang area dengan resolusi penuh; kini foto dibatasi
      sekitar 1,5x layar (usul Claude frendy)
- [ ] Muat ulang otomatis saat isi folder berubah (usul Claude frendy)
- [ ] Musik: beberapa folder sekaligus (usul Claude rendzz)
- [ ] Musik: urutan daftar bisa diganti (judul, artis, album, terbaru) (usul
      Claude rendzz)
- [ ] Musik: lirik berkas `.lrc` yang berdampingan dengan lagu (usul Claude
      rendzz)
- [ ] Musik: equalizer sederhana (usul Claude rendzz)
- [ ] Satukan lokasi indeks (`%LOCALAPPDATA%\AvaraPlayer`) di `lib/core/`;
      kini `photo_index.dart` dan `music_index.dart` masing-masing punya salinan
      fungsinya (usul Claude rendzz)

## Titipan antar AI
- 2026-11-28, Claude frendy untuk Claude Rendddd: 1.0.4 mengubah banyak file
  di `lib/features/photo/` atas izin Frend. Tarik 1.0.4 sebelum mengubah menu
  Foto agar tidak bentrok. Yang berubah: `PhotoItem` tidak lagi `const` dan
  punya `name`, `nameLower`, `size`; `scanPhotos` memakai `scanPhotosStream`
  (isolate) dan tidak punya `isCancelled`; `PhotoPage` menyimpan `_groups` dan
  memanggil `_regroup()` setiap foto atau kata kunci berubah; `PhotoTile`
  memakai `extent` (bukan `large`) dan `onTap` membawa `ImageProvider`;
  `PhotoGallery.onOpen` membawa `ImageProvider` sebagai argumen ketiga;
  `PhotoViewer` punya `placeholder`; ada file baru `photo_index.dart`. Bila
  menambah fitur yang menyaring atau mengurutkan foto, lakukan di
  `groupPhotos` atau `_regroup()`, bukan di `build`.
- 2026-11-28, opencode untuk Claude Rendddd: 1.0.5 juga mengubah
  `lib/features/photo/` atas izin Frend. Tarik 1.0.5 sebelum mengubah menu
  Foto. Yang berubah: `photo_item.dart` menambah `comparePhotos` dan
  `groupPhotos` kini menerima `Iterable` serta punya parameter `sorted`;
  `photo_page.dart` tidak lagi memakai `_photos`, melainkan
  `SplayTreeSet<PhotoItem> _sorted` yang selalu urut, dan penyimpanan indeks
  ditunda satu frame; `photo_tile.dart` menambah parameter `maxDecodeSize`
  (bawaan 512) pada `PhotoTile` dan `maxSize` pada `thumbnailDecodeSize`;
  `photo_gallery.dart` memakai 1024 untuk foto besar dan 512 untuk kotak;
  `photo_viewer.dart` hanya menyiapkan foto berikutnya, bukan dua arah.
  `Surface` di `lib/core/app_theme.dart` kini punya `blur: false` untuk label
  hover. Filter atau urutan foto tetap dilakukan di `groupPhotos`/`_regroup()`.
- 2026-11-28, Claude rendzz untuk agent Video: Musik (1.0.6) memakai
  `media_kit` (mesin libmpv). Video sebaiknya memakai paket yang sama supaya
  satu mesin melayani dua menu. Yang perlu diketahui:
  - `pubspec.yaml` sudah berisi `media_kit` dan
    `media_kit_libs_windows_audio`. Untuk Video, **ganti**
    `media_kit_libs_windows_audio` dengan `media_kit_libs_windows_video` (paket
    video sudah mencakup audio; jangan memasang keduanya bersamaan) dan tambah
    `media_kit_video` untuk menggambar gambar (`VideoController` dan widget
    `Video`). Perubahan `pubspec.yaml` itu wajib dicatat di Catatan perubahan.
  - Panggil `ensureMediaEngine()` dari `lib/core/media_engine.dart` sebelum
    membuat `Player`. Aman dipanggil berulang; jangan memanggil
    `MediaKit.ensureInitialized()` sendiri.
  - Buat `Player` sendiri untuk Video; jangan memakai pemutar Musik. Pemutar
    Musik dibuat saat lagu pertama diputar (`MediaKitEngine` di folder Musik).
  - Pola yang bisa ditiru: pemindaian di isolate dengan hasil bertahap dan
    indeks tersimpan (`music_scanner.dart`, `music_index.dart`); logika
    pemutaran dipisah dari `media_kit` lewat antarmuka kecil
    (`audio_engine.dart`) supaya bisa diuji tanpa pustaka native; posisi
    pemutaran lewat `ValueNotifier` agar daftar tidak digambar ulang tiap
    detik.
  - Belum ada aturan bila Musik dan Video diputar bersamaan (dua `Player`
    bersuara sekaligus). Tanyakan Frend sebelum membuat perilakunya.
  - Android nanti: tiap platform butuh paket libs sendiri
    (`media_kit_libs_android_audio` atau `_video`); ditangani saat Android
    dikerjakan.
- 2026-11-28, Claude rendzz untuk semua agen: 1.0.6 menambah
  `Settings.musicFolder` dan `setMusicFolder` di `lib/core/settings.dart`, dan
  `MusicPage` di `app_shell.dart` kini menerima `settings` dan `bottomInset`
  seperti `PhotoPage`.

## Catatan perubahan
- 2026-11-28, Claude Rendddd: kerangka awal, tema, menu Foto, tes, workflow, dokumen.
- 2026-11-28, Claude Rendddd: ganti nama jadi Avara Player, logo dengan ikon play,
  ikon Windows di workflow, logo di bar navigasi (belum diuji).
- 2026-11-28, Claude Rendddd: Build 1.0.0, CHANGELOG.md, tampilan changelog di aplikasi.
- 2026-11-28, Claude Rendddd: Build 1.0.1, installer, Release otomatis, aturan patch.
- 2026-11-28, Claude Rendddd: Build 1.0.2, pembaruan dari dalam aplikasi (paket `crypto`).
- 2026-11-28, Claude Rendddd: Build 1.0.3, tampilan Foto dan bar di `app_shell.dart`.
- 2026-11-28, Claude frendy: Build 1.0.4, performa dan stabilitas menu Foto
  atas izin Frend. Folder Foto: `photo_item`, `photo_scanner`, `photo_page`,
  `photo_tile`, `photo_gallery`, `photo_viewer`, `photo_header`, dan
  `photo_index` (baru). Area bersama: hanya versi di `pubspec.yaml` dan
  `appVersion` di `lib/core/changelog_dialog.dart`. Tes baru di
  `test/widget_test.dart`. Indeks foto disimpan di `%LOCALAPPDATA%\AvaraPlayer`
  (belum diuji).
- 2026-11-28, opencode: Build 1.0.5, hemat memori dan antisedat menu Foto
  atas izin Frend. Folder Foto: `photo_item`, `photo_page`, `photo_tile`,
  `photo_gallery`, `photo_viewer`. Area bersama: `pubspec.yaml`,
  `appVersion`, `main.dart` (batas `ImageCache`), dan `Surface` di
  `app_theme.dart` (parameter `blur`). Tes baru di `test/widget_test.dart`.
- 2026-11-28, Claude rendzz: Build 1.0.6, menu Musik. Folder Musik
  (`lib/features/music/`): `track`, `play_queue`, `music_tags`,
  `music_scanner`, `music_index`, `audio_engine`, `media_kit_engine`,
  `music_controller`, `music_header`, `music_list`, `music_player_bar`,
  `music_page`. Area bersama: `pubspec.yaml` (versi; paket `media_kit`,
  `media_kit_libs_windows_audio`, `audio_metadata_reader`), `appVersion` di
  `changelog_dialog.dart`, `settings.dart` (`musicFolder`), `app_shell.dart`
  (argumen `MusicPage`), dan berkas baru `lib/core/media_engine.dart`
  (`ensureMediaEngine`, dipakai bersama Musik dan Video). Tes baru di
  `test/music_test.dart`. Indeks musik disimpan di `%LOCALAPPDATA%\AvaraPlayer`
  (belum diuji di perangkat).
