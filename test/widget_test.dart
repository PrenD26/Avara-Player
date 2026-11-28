import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:avara_player/core/changelog_dialog.dart';
import 'package:avara_player/core/update_service.dart';
import 'package:avara_player/features/photo/gallery_layout.dart';
import 'package:avara_player/features/photo/photo_index.dart';
import 'package:avara_player/features/photo/photo_item.dart';
import 'package:avara_player/features/photo/photo_scanner.dart';
import 'package:avara_player/features/photo/photo_tile.dart';

void main() {
  PhotoItem photo(String name, DateTime date) =>
      PhotoItem(path: 'C:\\foto\\$name', modified: date);

  test('versi teratas changelog sama dengan pubspec', () {
    final version = RegExp(r'^version: ([0-9.]+)\+', multiLine: true)
        .firstMatch(File('pubspec.yaml').readAsStringSync())!
        .group(1);
    final latest = RegExp(r'^## Build ([0-9.]+)', multiLine: true)
        .firstMatch(File('CHANGELOG.md').readAsStringSync())!
        .group(1);
    expect(latest, version);
    expect(appVersion, version);
  });

  test('perbandingan versi memakai angka', () {
    expect(isNewerVersion('1.0.10', '1.0.9'), isTrue);
    expect(isNewerVersion('1.0.2', '1.0.2'), isFalse);
    expect(isNewerVersion('1.0.1', '1.1.0'), isFalse);
  });

  test('rilis dibaca hanya bila installernya dari repo ini', () {
    Map<String, Object> release(String link) => {
          'tag_name': 'v1.0.3',
          'body': 'catatan',
          'assets': [
            {
              'name': 'AvaraPlayer-Setup-1.0.3.exe',
              'browser_download_url': link,
              'size': 10,
              'digest': 'sha256:ABC',
            },
          ],
        };
    const file = 'v1.0.3/AvaraPlayer-Setup-1.0.3.exe';
    final ok = parseRelease(release(
        'https://github.com/PrenD26/Avara-Player/releases/download/$file'));
    expect(ok?.version, '1.0.3');
    expect(ok?.sha256Hex, 'abc');
    expect(parseRelease(release('https://example.com/$file')), isNull);
    expect(parseRelease({'message': 'Not Found'}), isNull);
  });

  test('tinggi galeri dan bulan aktif', () {
    // Lebar 906 dengan jarak 2: 5 kolom.
    final m = GridMetrics(908, 2);
    expect(m.columns, 5);
    expect(m.tile, 180);
    expect(m.hasHero(6), isFalse);
    expect(m.hasHero(7), isTrue);
    expect(m.bodyHeight(7), 362);
    expect(m.bodyHeight(8), 544);
    expect(m.bodyHeight(5), 180);
    final starts = sectionStarts([7, 5], m, 100);
    expect(starts, [100, 462]);
    expect(sectionAt(starts, 461), 0);
    expect(sectionAt(starts, 462), 1);
  });

  test('hanya format yang didukung', () {
    expect(isSupportedPhoto('a.JPG'), isTrue);
    expect(isSupportedPhoto('a.heic'), isFalse);
    expect(isSupportedPhoto('tanpa_ekstensi'), isFalse);
  });

  test('dikelompokkan per bulan, terbaru dulu, bisa dicari', () {
    final photos = [
      photo('lama.jpg', DateTime(2025, 9, 1)),
      photo('pantai.jpg', DateTime(2026, 11, 2)),
      photo('kota.png', DateTime(2026, 11, 20)),
    ];
    final groups = groupPhotos(photos);
    expect(groups.map((g) => g.label), ['November 2026', 'September 2025']);
    expect(groups.first.items.first.name, 'kota.png');
    expect(groupPhotos(photos, query: 'PANT').single.items.single.name,
        'pantai.jpg');
  });

  test('pemindaian mencakup subfolder dan melewati folder tersembunyi',
      () async {
    final root = await Directory.systemTemp.createTemp('foto_');
    addTearDown(() => root.delete(recursive: true));
    final s = Platform.pathSeparator;
    for (final path in ['a.jpg', 'sub${s}b.png', '.cache${s}c.jpg', 'd.txt']) {
      await File('${root.path}$s$path').create(recursive: true);
    }
    final result = await scanPhotos(root.path);
    expect(result.photos.map((p) => p.name).toSet(), {'a.jpg', 'b.png'});
  });

  test('nama file dibaca dari path Windows maupun Unix', () {
    final win = PhotoItem(
      path: 'C:\\foto\\Liburan\\Pantai.JPG',
      modified: DateTime(2026),
    );
    expect(win.name, 'Pantai.JPG');
    expect(win.nameLower, 'pantai.jpg');
    expect(PhotoItem(path: '/a/b.png', modified: DateTime(2026)).name, 'b.png');
  });

  test('tanggal yang sama diurutkan menurut path', () {
    final day = DateTime(2026, 11, 2);
    final groups = groupPhotos([photo('b.jpg', day), photo('a.jpg', day)]);
    expect(groups.single.items.map((p) => p.name), ['a.jpg', 'b.jpg']);
  });

  test('urutan foto: terbaru dulu, path sebagai penentu', () {
    final day = DateTime(2026, 11, 2);
    expect(comparePhotos(photo('a.jpg', day), photo('b.jpg', day)), lessThan(0));
    expect(
      comparePhotos(
        photo('a.jpg', day),
        photo('a.jpg', day.add(const Duration(days: 1))),
      ),
      greaterThan(0),
    );
  });

  test('daftar yang sudah terurut tidak diurutkan ulang', () {
    final day = DateTime(2026, 11, 2);
    final groups = groupPhotos(
      [photo('b.jpg', day), photo('a.jpg', day)],
      sorted: true,
    );
    expect(groups.single.items.map((p) => p.name), ['b.jpg', 'a.jpg']);
  });

  test('daftar foto bisa dikodekan datar lalu dibaca kembali', () {
    final photos = [
      PhotoItem(
        path: 'C:\\foto\\a.jpg',
        modified: DateTime(2026, 11, 2),
        size: 5,
      ),
      PhotoItem(
        path: 'C:\\foto\\b.png',
        modified: DateTime(2025, 9, 1),
        size: 7,
      ),
    ];
    final back = decodePhotos(encodePhotos(photos));
    expect(back.map((p) => p.path), photos.map((p) => p.path));
    expect(back.map((p) => p.modified), photos.map((p) => p.modified));
    expect(back.map((p) => p.size), [5, 7]);
  });

  test('pemindaian mengirim hasil bertahap lalu selesai', () async {
    final root = await Directory.systemTemp.createTemp('foto_');
    addTearDown(() => root.delete(recursive: true));
    for (var i = 0; i < 650; i++) {
      File('${root.path}${Platform.pathSeparator}f$i.jpg').createSync();
    }
    final batches = await scanPhotosStream(root.path).toList();
    expect(batches.last.done, isTrue);
    expect(batches.length, greaterThan(2));
    expect(batches.fold<int>(0, (sum, b) => sum + b.photos.length), 650);
  });

  test('folder yang tidak ada menghasilkan FileSystemException', () async {
    final missing = '${Directory.systemTemp.path}${Platform.pathSeparator}'
        'tidak_ada_${DateTime.now().microsecondsSinceEpoch}';
    await expectLater(
      scanPhotos(missing),
      throwsA(isA<FileSystemException>()),
    );
  });

  test('indeks foto disimpan, dibaca kembali, dan kebal file rusak', () async {
    final dir = await Directory.systemTemp.createTemp('indeks_');
    addTearDown(() => dir.delete(recursive: true));
    final index = PhotoIndex(dir);
    final photos = [
      photo('a.jpg', DateTime(2026, 11, 2)),
      photo('b.png', DateTime(2025, 9, 1)),
    ];
    expect(await index.load('C:\\foto'), isNull);

    await index.save('C:\\foto', photos);
    final loaded = await index.load('C:\\foto');
    expect(loaded?.map((p) => p.path), photos.map((p) => p.path));
    expect(loaded?.first.modified, photos.first.modified);
    expect(await index.load('C:\\folder_lain'), isNull);

    for (final file in dir.listSync().whereType<File>()) {
      file.writeAsStringSync('bukan json');
    }
    expect(await index.load('C:\\foto'), isNull);
  });

  test('ukuran dekode dibulatkan dan dibatasi', () {
    expect(thumbnailDecodeSize(100, 1), 256);
    expect(thumbnailDecodeSize(180, 1), 384);
    expect(thumbnailDecodeSize(180, 2), 512);
    expect(thumbnailDecodeSize(362, 1.25), 512);
    expect(thumbnailDecodeSize(5000, 2), 512);
    expect(thumbnailDecodeSize(5000, 2, maxSize: 1024), 1024);
    expect(thumbnailDecodeSize(180, 2, maxSize: 1024), 512);
  });
}
