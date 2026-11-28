import 'dart:math';

import 'track.dart';

enum RepeatMode { off, all, one }

/// Antrean putar: urutan lagu, acak, dan ulang. Murni logika, tanpa pemutar.
class PlayQueue {
  List<Track> _tracks = const [];

  /// Urutan putar sebagai indeks ke [_tracks].
  List<int> _order = const [];
  int _pos = -1;
  bool _shuffle = false;

  RepeatMode repeat = RepeatMode.off;

  bool get shuffle => _shuffle;
  int get length => _tracks.length;

  Track? get current =>
      _pos < 0 || _pos >= _order.length ? null : _tracks[_order[_pos]];

  /// Mengisi antrean dengan [tracks] dan mulai dari [start]. Dengan acak
  /// hidup, lagu awal tetap yang pertama dan sisanya diacak.
  void load(List<Track> tracks, int start, {Random? random}) {
    _tracks = List.of(tracks);
    if (_tracks.isEmpty) {
      _order = const [];
      _pos = -1;
      return;
    }
    _build(max(0, min(start, _tracks.length - 1)), random ?? Random());
  }

  void _build(int first, Random random) {
    final all = List<int>.generate(_tracks.length, (i) => i);
    if (!_shuffle) {
      _order = all;
      _pos = first;
      return;
    }
    all.remove(first);
    all.shuffle(random);
    _order = [first, ...all];
    _pos = 0;
  }

  /// Mengubah mode acak tanpa mengganti lagu yang sedang diputar.
  void setShuffle(bool value, {Random? random}) {
    if (value == _shuffle) return;
    _shuffle = value;
    if (_tracks.isEmpty) return;
    final now = _pos < 0 || _pos >= _order.length ? 0 : _order[_pos];
    _build(now, random ?? Random());
  }

  /// Lagu berikutnya, atau `null` bila antrean habis. [auto] true bila lagu
  /// sebelumnya selesai sendiri; pada ulang satu lagu, lagu yang sama diulang.
  Track? next({bool auto = false}) {
    if (_order.isEmpty) return null;
    if (auto && repeat == RepeatMode.one) return current;
    if (_pos + 1 < _order.length) {
      _pos++;
      return current;
    }
    if (repeat == RepeatMode.all) {
      _pos = 0;
      return current;
    }
    return null;
  }

  /// Lagu sebelumnya. Di lagu pertama, antrean berputar ke yang terakhir pada
  /// ulang semua, selain itu lagu pertama diulang dari awal.
  Track? previous() {
    if (_order.isEmpty) return null;
    if (_pos > 0) {
      _pos--;
    } else if (repeat == RepeatMode.all) {
      _pos = _order.length - 1;
    }
    return current;
  }
}
