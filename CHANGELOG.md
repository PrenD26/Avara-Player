# Changelog Avara Player

## Build 1.0.6 (28 November 2026)

Menu Musik sudah bisa dipakai.

### Baru
- Menu Musik: pilih folder musik (diingat), subfolder ikut dipindai di latar
  belakang
- Daftar lagu langsung tampil saat aplikasi dibuka; judul, artis, album, dan
  lama lagu dibaca dari tag file, dan bila tidak ada tag dipakai nama file
- Pencarian menurut judul, artis, atau album
- Pemutar: putar/jeda, lagu sebelumnya/berikutnya, geser posisi, volume, acak,
  dan ulangi semua lagu atau satu lagu
- Format MP3, FLAC, WAV, M4A, AAC, OGG, dan OPUS
- Tampilan daftar dan bar pemutar mengikuti tema Classic dan Glass

### Diubah
- Ukuran installer bertambah karena membawa mesin pemutar audio

## Build 1.0.5 (28 November 2026)

Menu Foto lebih hemat memori dan tidak mudah tersendat.

### Diubah
- Foto di galeri dimuat dengan ukuran lebih kecil di layar beresolusi
  tinggi, jadi pemakaian memori turun
- Penampil layar penuh hanya menyiapkan foto berikutnya, tidak dua foto
  sekaligus
- Daftar foto tidak lagi diurutkan ulang setiap kali pemindaian menambah
  foto; pencarian juga tidak mengurutkan ulang
- Batas cache gambar diturunkan agar galeri besar tidak menahan terlalu
  banyak gambar
- Label nama file saat kursor di atas foto tidak lagi memakai efek kaca
  buram

### Diperbaiki
- Daftar foto lama tetap tampil bila muat ulang gagal membaca folder
- Memilih folder yang gagal tidak lagi membuat aplikasi diam tanpa pesan
- Indeks foto tidak ditimpa hasil kosong saat sebagian folder tidak terbaca
- Penyimpanan indeks tidak lagi menahan tampilan saat pemindaian selesai

## Build 1.0.4 (28 November 2026)

Menu Foto lebih cepat dan ringan.

### Baru
- Daftar foto tersimpan, sehingga galeri langsung tampil saat aplikasi dibuka berikutnya
- Foto muncul bertahap selagi folder dipindai, dengan penanda kecil di bar atas
- Saat foto dibuka layar penuh, pratinjau kecilnya tampil seketika

### Diubah
- Folder dipindai di latar belakang, jadi aplikasi tidak tersendat
- Muat ulang tidak lagi mengosongkan galeri; daftar lama tetap terlihat sampai selesai
- Pencarian menunggu sebentar setelah berhenti mengetik, jadi lebih mulus
- Foto di galeri dimuat dengan ukuran sesuai kotaknya, lebih hemat memori
- Foto layar penuh dimuat sesuai ukuran layar, dan foto di sebelahnya disiapkan lebih dulu agar perpindahan cepat
- Foto beresolusi sangat tinggi saat diperbesar paling dekat bisa tidak setajam aslinya

### Diperbaiki
- Foto dengan tanggal ubah yang sama kini selalu muncul dalam urutan yang tetap

## Build 1.0.3 (28 November 2026)

Penyegaran tampilan menu Foto.

### Baru
- Foto besar di awal tiap bulan
- Nama bulan di judul mengikuti posisi gulir
- Foto sedikit membesar dan nama file muncul saat disorot kursor

### Diubah
- Tema Classic: bar navigasi datar dengan garis penanda, kontrol lebih ringkas
- Tema Glass: foto memenuhi jendela, judul bulan besar, pencarian ringkas,
  dan tombol kaca melayang
- Tampilan folder kosong lebih jelas

## Build 1.0.2 (28 November 2026)

Pembaruan dari dalam aplikasi.

### Baru
- Aplikasi mengecek versi baru saat dibuka dan menampilkan isi perubahannya
- Tombol "Update" untuk mengunduh dan memasang, lalu aplikasi terbuka lagi
- Tombol "Cek pembaruan" di jendela Pembaruan

## Build 1.0.1 (28 November 2026)

Installer Windows.

### Baru
- Installer `AvaraPlayer-Setup` yang menimpa versi lama, dengan pintasan di
  Start Menu dan pilihan ikon desktop
- Installer terbit otomatis di GitHub Releases untuk setiap versi baru
- Runtime Visual C++ disertakan bersama aplikasi

## Build 1.0.0 (28 November 2026)

Rilis awal.

### Baru
- Aplikasi bernama Avara Player, dengan logo dan ikon play
- Menu Foto, Video, dan Musik; Video dan Musik masih kosong
- Tema Classic dan Glass yang pilihannya tersimpan
- Foto: pilih folder termasuk subfolder, folder diingat, muat ulang
- Foto: galeri per bulan dan pencarian nama file
- Foto: penampil layar penuh dengan zoom, panah kiri/kanan, Esc
- Foto: format JPG, JPEG, PNG, GIF, WEBP, BMP
- Tombol "Pembaruan" untuk membaca changelog di aplikasi
- Build Windows otomatis lewat GitHub Actions
