import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'music_tags.dart';
import 'track.dart';

class MusicScanResult {
  const MusicScanResult(this.tracks, this.skippedFolders);

  final List<Track> tracks;
  final int skippedFolders;
}

/// Sebagian hasil pemindaian. Batch terakhir menandai selesai ([done]).
class MusicScanBatch {
  const MusicScanBatch(
    this.tracks, {
    this.done = false,
    this.skippedFolders = 0,
  });

  final List<Track> tracks;
  final bool done;

  /// Jumlah folder yang tidak bisa dibaca; hanya terisi pada batch terakhir.
  final int skippedFolders;
}

/// Memindai folder beserta subfolder di isolate terpisah, jadi antarmuka tidak
/// tersendat. Tag dibaca di isolate yang sama. Hasil dikirim bertahap.
///
/// [known] adalah daftar lagu hasil pemindaian sebelumnya dalam bentuk datar
/// ([encodeTracks]). File yang tanggal ubah dan ukurannya tidak berubah tidak
/// dibaca ulang tagnya.
///
/// Aliran berakhir dengan error [FileSystemException] bila folder utama tidak
/// ada atau pemindaian terhenti. Berhenti mendengarkan aliran menghentikan
/// isolate-nya.
Stream<MusicScanBatch> scanMusicStream(
  String root, {
  List<Object> known = const [],
}) {
  late final StreamController<MusicScanBatch> controller;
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
            controller.add(MusicScanBatch(decodeTracks(message[1] as List)));
          case 'done':
            controller.add(
              MusicScanBatch(
                const [],
                done: true,
                skippedFolders: message[1] as int,
              ),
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
        [port.sendPort, root, known],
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

  controller = StreamController<MusicScanBatch>(
    onListen: start,
    onCancel: shutdown,
  );
  return controller.stream;
}

/// Seperti [scanMusicStream], tetapi menunggu sampai selesai.
/// Melempar [FileSystemException] bila folder utama tidak ada.
Future<MusicScanResult> scanMusic(
  String root, {
  List<Object> known = const [],
}) async {
  final tracks = <Track>[];
  var skipped = 0;
  await for (final batch in scanMusicStream(root, known: known)) {
    tracks.addAll(batch.tracks);
    if (batch.done) skipped = batch.skippedFolders;
  }
  return MusicScanResult(tracks, skipped);
}

/// Jumlah lagu per kiriman, dan jeda terlama sebelum kiriman berikutnya.
/// Lebih kecil dari Foto karena membaca tag lebih lama.
const _batchSize = 100;
const _batchMillis = 250;

/// Berjalan di isolate terpisah, jadi boleh memakai API sinkron.
void _scanWorker(List<Object> args) {
  final send = args[0] as SendPort;
  final root = args[1] as String;
  final known = args[2] as List<Object>;
  try {
    final rootDir = Directory(root);
    if (!rootDir.existsSync()) {
      send.send(['error', 'Folder tidak ditemukan']);
      return;
    }
    // path -> posisi lagu itu di [known].
    final knownAt = <String, int>{};
    for (var i = 0; i + trackFields <= known.length; i += trackFields) {
      final path = known[i];
      if (path is String) knownAt[path] = i;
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
        } else if (entity is File && isSupportedTrack(entity.path)) {
          FileStat stat;
          try {
            stat = entity.statSync();
          } on FileSystemException {
            continue;
          }
          if (stat.type == FileSystemEntityType.notFound) continue;
          final path = entity.path;
          final millis = stat.modified.millisecondsSinceEpoch;
          final at = knownAt[path];
          if (at != null &&
              known[at + 1] == millis &&
              known[at + 2] == stat.size) {
            batch.addAll(known.sublist(at, at + trackFields));
          } else {
            final tags = readTrackTags(path);
            batch
              ..add(path)
              ..add(millis)
              ..add(stat.size)
              ..add(tags.title)
              ..add(tags.artist)
              ..add(tags.album)
              ..add(tags.durationMs);
          }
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
