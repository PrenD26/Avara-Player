import 'dart:math';

import 'package:media_kit/media_kit.dart';

import '../../core/media_engine.dart';
import 'audio_engine.dart';

/// [AudioEngine] di atas `media_kit` (libmpv). Satu `Player` per objek;
/// dibuat hanya saat lagu pertama diputar.
class MediaKitEngine implements AudioEngine {
  MediaKitEngine() : _player = _create();

  final Player _player;

  static Player _create() {
    ensureMediaEngine();
    return Player();
  }

  @override
  Stream<bool> get playing => _player.stream.playing;

  @override
  Stream<Duration> get position => _player.stream.position;

  @override
  Stream<Duration> get duration => _player.stream.duration;

  @override
  Stream<bool> get completed => _player.stream.completed;

  @override
  Future<void> open(String path) => _player.open(Media(path), play: true);

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> setVolume(double volume) =>
      _player.setVolume(max(0.0, min(100.0, volume * 100)));

  @override
  Future<void> dispose() => _player.dispose();
}
