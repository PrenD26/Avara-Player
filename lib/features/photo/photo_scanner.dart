import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'photo_item.dart';

class ScanResult {
  const ScanResult(this.photos, this.skippedFolders);

  final List<PhotoItem> photos;
  final int skippedFolders;
}

/// Sebagian hasil pemindaian. Batch terakhir menandai selesai ([done]).
class ScanBatch {
  const ScanBatch(this.photos, {this.done = false, this.skippedFolders = 0});

  final List<PhotoItem> photos;
  final bool done;

  /// Jumlah folder yang tidak bisa dibaca; hanya terisi pada batch terakhir.
  final int skippedFolders;
}

/// Memindai folder beserta subfolder di isolate terpisah, jadi antarmuka tidak
/// tersendat. Hasil dikirim bertahap. Folder yang tidak bisa dibaca dilewati.
/// Aliran berakhir dengan error [FileSystemException] bila folder utama tidak
/// ada atau pemindaian terhenti. Berhenti mendengarkan aliran menghentikan
/// isolate-nya.
Stream<ScanBatch> scanPhotosStream(String root) {
  late final StreamController<ScanBatch> controller;
  ReceivePort? receive;
  Isolate? isolate;

  void shutdown() {
    receive?.close();
    receive = null;
    isolate?.kill(priority: Isolate.immediate);
    isolate = null;
  }

  void fail(String message) {
    if (controller.isClosed) return;
    controller.addError(FileSystemException(message, root));
    shutdown();
    controller.close();
  }

  Future<void> start() async {
    final port = ReceivePort();
    receive = port;
    port.listen((message) {
      if (controller.isClosed) return;
      if (message is List && message.isNotEmpty) {
        switch (message[0]) {
          case 'batch':
            controller.add(ScanBatch(decodePhotos(message[1] as List)));
          case 'done':
            controller.add(
              ScanBatch(const [], done: true, skippedFolders: message[1] as int),
            );
            shutdown();
            controller.close();
          case 'error':
            fail(message[1] as String);
        }
      } else if (message == null) {
        // Isolate berhenti tanpa memberi kabar.
        fail('Pemindaian terhenti');
      }
    });
    try {
      final spawned = await Isolate.spawn<List<Object>>(
        _scanWorker,
        [port.sendPort, root],
        onExit: port.sendPort,
      );
      if (receive == null) {
        // Aliran sudah dibatalkan selagi isolate dibuat.
        spawned.kill(priority: Isolate.immediate);
      } else {
        isolate = spawned;
      }
    } catch (_) {
      fail('Pemindaian tidak bisa dimulai');
    }
  }

  controller = StreamController<ScanBatch>(
    onListen: start,
    onCancel: shutdown,
  );
  return controller.stream;
}

/// Seperti [scanPhotosStream], tetapi menunggu sampai selesai.
/// Melempar [FileSystemException] bila folder utama tidak ada.
Future<ScanResult> scanPhotos(String root) async {
  final photos = <PhotoItem>[];
  var skipped = 0;
  await for (final batch in scanPhotosStream(root)) {
    photos.addAll(batch.photos);
    if (batch.done) skipped = batch.skippedFolders;
  }
  return ScanResult(photos, skipped);
}

/// Jumlah foto per kiriman, dan jeda terlama sebelum kiriman berikutnya.
const _batchSize = 300;
const _batchMillis = 250;

/// Berjalan di isolate terpisah, jadi boleh memakai API sinkron.
void _scanWorker(List<Object> args) {
  final send = args[0] as SendPort;
  final root = args[1] as String;
  try {
    final rootDir = Directory(root);
    if (!rootDir.existsSync()) {
      send.send(['error', 'Folder tidak ditemukan']);
      return;
    }
    final pending = <Directory>[rootDir];
    var skipped = 0;
    var batch = <Object>[];
    var inBatch = 0;
    final clock = Stopwatch()..start();

    void flush() {
      if (batch.isNotEmpty) send.send(['batch', batch]);
      batch = <Object>[];
      inBatch = 0;
      clock.reset();
    }

    while (pending.isNotEmpty) {
      final dir = pending.removeLast();
      List<FileSystemEntity> entries;
      try {
        entries = dir.listSync(followLinks: false);
      } on FileSystemException {
        skipped++;
        continue;
      }
      for (final entity in entries) {
        if (entity is Directory) {
          final segments = entity.path.split(Platform.pathSeparator);
          if (!segments.last.startsWith('.')) pending.add(entity);
        } else if (entity is File && isSupportedPhoto(entity.path)) {
          FileStat stat;
          try {
            stat = entity.statSync();
          } on FileSystemException {
            continue;
          }
          if (stat.type == FileSystemEntityType.notFound) continue;
          batch
            ..add(entity.path)
            ..add(stat.modified.millisecondsSinceEpoch)
            ..add(stat.size);
          inBatch++;
          if (inBatch >= _batchSize ||
              clock.elapsedMilliseconds >= _batchMillis) {
            flush();
          }
        }
      }
    }
    flush();
    send.send(['done', skipped]);
  } catch (_) {
    send.send(['error', 'Pemindaian gagal']);
  }
}
