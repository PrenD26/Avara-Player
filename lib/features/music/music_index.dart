import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';

import 'track.dart';

const _indexVersion = 1;

/// Daftar lagu terakhir yang diketahui untuk satu folder, disimpan di
/// perangkat agar daftar langsung tampil saat aplikasi dibuka dan tag tidak
/// perlu dibaca ulang. Pemindaian tetap berjalan di belakang untuk
/// memperbaruinya.
///
/// Semua kegagalan dianggap "tidak ada indeks". Aplikasi tidak boleh mati
/// karenanya.
class MusicIndex {
  const MusicIndex(this.directory);

  /// Folder penyimpanan di perangkat ini, atau `null` bila tidak ditemukan.
  factory MusicIndex.standard() => MusicIndex(_defaultDirectory());

  final Directory? directory;

  static Directory? _defaultDirectory() {
    final env = Platform.environment;
    final local = env['LOCALAPPDATA'];
    if (local != null && local.isNotEmpty) {
      return Directory('$local${Platform.pathSeparator}AvaraPlayer');
    }
    final home = env['HOME'];
    if (home != null && home.isNotEmpty) {
      return Directory('$home/.cache/avara_player');
    }
    return null;
  }

  String? _filePath(String root) {
    final dir = directory;
    if (dir == null) return null;
    final key = sha256.convert(utf8.encode(root)).toString().substring(0, 24);
    return '${dir.path}${Platform.pathSeparator}musik_$key.json';
  }

  /// Membaca indeks untuk [root]. `null` bila belum ada atau tidak terbaca.
  Future<List<Track>?> load(String root) async {
    final path = _filePath(root);
    if (path == null) return null;
    try {
      final flat =
          await Isolate.run<List<Object>?>(() => _readFlat(path, root));
      return flat == null ? null : decodeTracks(flat);
    } catch (_) {
      return null;
    }
  }

  /// Menyimpan indeks untuk [root]. Gagal menyimpan tidak dilaporkan.
  Future<void> save(String root, List<Track> tracks) async {
    final dir = directory;
    final path = _filePath(root);
    if (dir == null || path == null) return;
    final flat = encodeTracks(tracks);
    final dirPath = dir.path;
    try {
      await Isolate.run<void>(() => _writeFlat(dirPath, path, root, flat));
    } catch (_) {
      // Indeks hanya mempercepat; boleh dilewati.
    }
  }
}

List<Object>? _readFlat(String path, String root) {
  final file = File(path);
  if (!file.existsSync()) return null;
  final data = jsonDecode(file.readAsStringSync());
  if (data is! Map || data['v'] != _indexVersion || data['root'] != root) {
    return null;
  }
  final items = data['items'];
  if (items is! List) return null;
  final flat = <Object>[];
  for (final item in items) {
    if (item is! List || item.length != trackFields) continue;
    if (item[0] is String &&
        item[1] is int &&
        item[2] is int &&
        item[3] is String &&
        item[4] is String &&
        item[5] is String &&
        item[6] is int) {
      flat.addAll(item.cast<Object>());
    }
  }
  return flat;
}

void _writeFlat(String dirPath, String path, String root, List<Object> flat) {
  Directory(dirPath).createSync(recursive: true);
  final items = <List<Object>>[
    for (var i = 0; i + trackFields <= flat.length; i += trackFields)
      flat.sublist(i, i + trackFields),
  ];
  // Tulis ke file sementara lalu ganti, agar file lama tidak rusak bila
  // aplikasi tertutup di tengah penulisan.
  final temp = File('$path.tmp');
  temp.writeAsStringSync(
    jsonEncode({'v': _indexVersion, 'root': root, 'items': items}),
  );
  temp.renameSync(path);
}
