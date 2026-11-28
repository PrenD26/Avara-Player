import 'dart:io';

import 'photo_item.dart';

class ScanResult {
  const ScanResult(this.photos, this.skippedFolders);

  final List<PhotoItem> photos;
  final int skippedFolders;
}

/// Memindai folder beserta subfolder. Folder yang tidak bisa dibaca dilewati.
/// Melempar [FileSystemException] bila folder utama tidak ada.
Future<ScanResult> scanPhotos(
  String root, {
  bool Function()? isCancelled,
}) async {
  if (!await Directory(root).exists()) {
    throw FileSystemException('Folder tidak ditemukan', root);
  }
  final photos = <PhotoItem>[];
  final pending = <Directory>[Directory(root)];
  var skipped = 0;

  while (pending.isNotEmpty) {
    if (isCancelled?.call() ?? false) break;
    final dir = pending.removeLast();
    try {
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is Directory) {
          final segments = entity.path.split(Platform.pathSeparator);
          if (!segments.last.startsWith('.')) pending.add(entity);
        } else if (entity is File && isSupportedPhoto(entity.path)) {
          final stat = await entity.stat();
          if (stat.type == FileSystemEntityType.notFound) continue;
          photos.add(PhotoItem(path: entity.path, modified: stat.modified));
        }
      }
    } on FileSystemException {
      skipped++;
    }
  }
  return ScanResult(photos, skipped);
}
