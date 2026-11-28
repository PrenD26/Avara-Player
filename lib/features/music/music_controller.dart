import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'audio_engine.dart';
import 'play_queue.dart';
import 'track.dart';

/// Mengatur pemutaran: lagu yang sedang diputar, antrean, acak, ulang, dan
/// volume. Pemutar sebenarnya baru dibuat saat lagu pertama diputar.
///
/// Posisi dan lama lagu ada di [position] dan [duration] (bukan lewat
/// `notifyListeners`) supaya daftar lagu tidak digambar ulang setiap detik.
class MusicController extends ChangeNotifier {
  MusicController({
    required AudioEngine Function() engineFactory,
    Random? random,
  })  : _factory = engineFactory,
        _random = random;

  final AudioEngine Function() _factory;
  final Random? _random;
  final _queue = PlayQueue();
  final _subs = <StreamSubscription<dynamic>>[];

  AudioEngine? _engine;
  Track? _current;
  bool _playing = false;
  bool _ended = false;
  bool _disposed = false;
  double _volume = 0.8;
  String? _error;

  final position = ValueNotifier<Duration>(Duration.zero);
  final duration = ValueNotifier<Duration>(Duration.zero);

  Track? get current => _current;
  bool get playing => _playing;
  double get volume => _volume;
  bool get shuffle => _queue.shuffle;
  RepeatMode get repeat => _queue.repeat;

  /// Pesan kesalahan terakhir, atau `null`.
  String? get error => _error;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  AudioEngine? _ensureEngine() {
    final existing = _engine;
    if (existing != null) return existing;
    try {
      final engine = _factory();
      _engine = engine;
      _subs
        ..add(engine.playing.listen((value) {
          if (_disposed) return;
          _playing = value;
          if (value) _ended = false;
          _notify();
        }))
        ..add(engine.position.listen((value) {
          if (!_disposed) position.value = value;
        }))
        ..add(engine.duration.listen((value) {
          // Lama dari pemutar lebih tepat daripada dari tag; 0 diabaikan.
          if (!_disposed && value > Duration.zero) duration.value = value;
        }))
        ..add(engine.completed.listen((done) {
          if (!_disposed && done) unawaited(_onCompleted());
        }));
      unawaited(_guard(() => engine.setVolume(_volume)));
      return engine;
    } catch (_) {
      _error = 'Pemutar tidak bisa dimulai.';
      _notify();
      return null;
    }
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // Kegagalan satu perintah tidak boleh mematikan aplikasi.
    }
  }

  /// Memutar [tracks] mulai dari [index]. Daftar itu menjadi antrean.
  Future<void> playList(List<Track> tracks, int index) async {
    _queue.load(tracks, index, random: _random);
    await _playCurrent();
  }

  Future<void> _playCurrent() async {
    final track = _queue.current;
    if (_disposed || track == null) return;
    final engine = _ensureEngine();
    if (engine == null) return;
    _current = track;
    _error = null;
    _ended = false;
    position.value = Duration.zero;
    duration.value = Duration(milliseconds: track.durationMs);
    _notify();
    try {
      await engine.open(track.path);
    } catch (_) {
      if (_disposed) return;
      _playing = false;
      _error = 'Lagu tidak bisa diputar.';
      _notify();
    }
  }

  Future<void> _onCompleted() async {
    if (_queue.next(auto: true) == null) {
      _ended = true;
      _playing = false;
      _notify();
      return;
    }
    await _playCurrent();
  }

  Future<void> togglePlay() async {
    final engine = _engine;
    if (engine == null || _current == null) return;
    if (_ended) {
      await _playCurrent();
    } else if (_playing) {
      await _guard(engine.pause);
    } else {
      await _guard(engine.play);
    }
  }

  Future<void> next() async {
    if (_queue.next() != null) await _playCurrent();
  }

  /// Bila lagu sudah berjalan lebih dari 3 detik, kembali ke awal lagu itu;
  /// selain itu ke lagu sebelumnya.
  Future<void> previous() async {
    if (_current == null) return;
    if (position.value > const Duration(seconds: 3)) {
      await seek(Duration.zero);
      return;
    }
    if (_queue.previous() != null) await _playCurrent();
  }

  Future<void> seek(Duration target) async {
    final engine = _engine;
    if (engine == null || _current == null) return;
    if (_disposed) return;
    position.value = target;
    await _guard(() => engine.seek(target));
  }

  void setVolume(double value) {
    _volume = max(0.0, min(1.0, value));
    _notify();
    final engine = _engine;
    if (engine != null) unawaited(_guard(() => engine.setVolume(_volume)));
  }

  void toggleShuffle() {
    _queue.setShuffle(!_queue.shuffle, random: _random);
    _notify();
  }

  /// Mati, lalu semua lagu, lalu satu lagu.
  void cycleRepeat() {
    _queue.repeat = switch (_queue.repeat) {
      RepeatMode.off => RepeatMode.all,
      RepeatMode.all => RepeatMode.one,
      RepeatMode.one => RepeatMode.off,
    };
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final sub in _subs) {
      unawaited(sub.cancel());
    }
    final engine = _engine;
    if (engine != null) unawaited(_guard(engine.dispose));
    position.dispose();
    duration.dispose();
    super.dispose();
  }
}
