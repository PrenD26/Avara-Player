import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:avara_player/core/changelog_dialog.dart';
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
