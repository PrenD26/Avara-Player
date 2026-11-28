# Avara Player

Aplikasi lokal untuk foto, video, dan musik. Windows dulu, Android di akhir.
Status dan rencana ada di [AGENTS.md](AGENTS.md).

## Jalankan di PC

Butuh Flutter 3.27 atau lebih baru dan Visual Studio dengan beban kerja
"Desktop development with C++".

    flutter create --platforms=windows --project-name avara_player .
    flutter pub get
    flutter test
    flutter run -d windows

Untuk ikon di PC, setelah `flutter create` salin `assets/icon/app_icon.ico`
ke `windows/runner/resources/`.

## Pasang aplikasi
Unduh `AvaraPlayer-Setup-x.y.z.exe` dari halaman Releases lalu jalankan.
Installer belum ditandatangani, jadi Windows SmartScreen bisa memberi
peringatan.

## Tanpa memasang Flutter

1. Unggah isi folder ini ke repo GitHub (termasuk folder `.github`).
2. Buka tab Actions, tunggu "Build Windows" selesai.
3. Unduh artifact `AvaraPlayer-windows`, ekstrak, jalankan `avara_player.exe`.
   Biarkan semua file dalam satu folder.
