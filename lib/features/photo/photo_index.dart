import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';

import 'photo_item.dart';

const _indexVersion = 1;

/// Daftar foto terakhir yang diketahui untuk satu folder, disimpan di perangkat
/// agar galeri langsung tampil saat aplikasi dibuka. Isinya hanya path, tanggal
/// ubah, dan ukuran; pemindaian tetap berjalan di belakang untuk memperbaruinya.
///
/// Semua kegagalan dianggap "tidak ada indeks". Aplikasi tidak boleh mati
/// karenanya.
class PhotoIndex {
  const PhotoIndex(this.directory);

  /// Folder penyimpanan di perangkat ini, atau `null` bila tidak ditemukan.
  factory PhotoIndex.standard() => PhotoIndex(_defaultDirectory());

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
    return '${dir.path}${Platform.pathSeparator}foto_$key.json';
  }

  /// Membaca indeks untuk [root]. `null` bila belum ada atau tidak terbaca.
  Future<List<PhotoItem>?> load(String root) async {
    final path = _filePath(root);
    if (path == null) return null;
    try {
      final flat =
          await Isolate.run<List<Object>?>(() => _readFlat(path, root));
      return flat == null ? null : decodePhotos(flat);
    } catch (_) {
      return null;
    }
  }

  /// Menyimpan indeks untuk [root]. Gagal menyimpan tidak dilaporkan.
  Future<void> save(String root, List<PhotoItem> photos) async {
    final dir = directory;
    final path = _filePath(root);
    if (dir == null || path == null) return;
    final flat = encodePhotos(photos);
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
    if (item is! List || item.length != 3) continue;
    final photoPath = item[0];
    final millis = item[1];
    final size = item[2];
    if (photoPath is String && millis is int && size is int) {
      flat
        ..add(photoPath)
        ..add(millis)
        ..add(size);
    }
  }
  return flat;
}

void _writeFlat(String dirPath, String path, String root, List<Object> flat) {
  Directory(dirPath).createSync(recursive: true);
  final items = <List<Object>>[
    for (var i = 0; i + 2 < flat.length; i += 3)
      [flat[i], flat[i + 1], flat[i + 2]],
  ];
  // Tulis ke file sementara lalu ganti, agar file lama tidak rusak bila
  // aplikasi tertutup di tengah penulisan.
  final temp = File('$path.tmp');
  temp.writeAsStringSync(
    jsonEncode({'v': _indexVersion, 'root': root, 'items': items}),
  );
  temp.renameSync(path);
}
