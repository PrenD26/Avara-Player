import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:avara_player/core/changelog_dialog.dart';
import 'package:avara_player/core/update_service.dart';
import 'package:avara_player/features/photo/gallery_layout.dart';
import 'package:avara_player/features/photo/photo_item.dart';
import 'package:avara_player/features/photo/photo_scanner.dart';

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
}
