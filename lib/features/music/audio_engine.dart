/// Pemutar audio yang dibutuhkan menu Musik. Dipisah dari `media_kit` agar
/// logika pemutaran bisa diuji tanpa pustaka native.
abstract class AudioEngine {
  Stream<bool> get playing;
  Stream<Duration> get position;
  Stream<Duration> get duration;

  /// Bernilai `true` ketika file yang diputar sampai habis.
  Stream<bool> get completed;

  /// Membuka file lalu langsung memutarnya.
  Future<void> open(String path);
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);

  /// Volume 0.0 sampai 1.0.
  Future<void> setVolume(double volume);
  Future<void> dispose();
}
