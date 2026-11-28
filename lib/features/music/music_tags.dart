import 'dart:io';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';

/// Tag yang dibaca dari file lagu. Kosong bila tidak terbaca.
class TrackTags {
  const TrackTags({
    this.title = '',
    this.artist = '',
    this.album = '',
    this.durationMs = 0,
  });

  final String title;
  final String artist;
  final String album;
  final int durationMs;
}

/// Membaca tag dari [path]. Gagal membaca (format tidak dikenal, file rusak,
/// izin) tidak pernah melempar; hasilnya `TrackTags()` kosong dan pemanggil
/// memakai nama file.
TrackTags readTrackTags(String path) {
  try {
    // Dibaca lewat dynamic dan per kolom: satu kolom yang tidak ada atau
    // rusak tidak menghilangkan kolom lain.
    final dynamic meta = readMetadata(File(path), getImage: false);
    return TrackTags(
      title: _text(() => meta.title),
      artist: _text(() => meta.artist),
      album: _text(() => meta.album),
      durationMs: _millis(() => meta.duration),
    );
  } catch (_) {
    return const TrackTags();
  }
}

String _text(dynamic Function() read) {
  try {
    final value = read();
    return value is String ? value.trim() : '';
  } catch (_) {
    return '';
  }
}

int _millis(dynamic Function() read) {
  try {
    final value = read();
    return value is Duration ? value.inMilliseconds : 0;
  } catch (_) {
    return 0;
  }
}
