import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:avara_player/features/music/audio_engine.dart';
import 'package:avara_player/features/music/music_controller.dart';
import 'package:avara_player/features/music/music_index.dart';
import 'package:avara_player/features/music/music_scanner.dart';
import 'package:avara_player/features/music/music_tags.dart';
import 'package:avara_player/features/music/play_queue.dart';
import 'package:avara_player/features/music/track.dart';

/// Pemutar palsu untuk menguji [MusicController] tanpa pustaka native.
class FakeEngine implements AudioEngine {
  final playingC = StreamController<bool>.broadcast(sync: true);
  final positionC = StreamController<Duration>.broadcast(sync: true);
  final durationC = StreamController<Duration>.broadcast(sync: true);
  final completedC = StreamController<bool>.broadcast(sync: true);
  final opened = <String>[];
  final seeks = <Duration>[];
  var failOpen = false;
  var disposed = false;

  @override
  Stream<bool> get playing => playingC.stream;
  @override
  Stream<Duration> get position => positionC.stream;
  @override
  Stream<Duration> get duration => durationC.stream;
  @override
  Stream<bool> get completed => completedC.stream;

  @override
  Future<void> open(String path) async {
    if (failOpen) throw StateError('gagal');
    opened.add(path);
    playingC.add(true);
  }

  @override
  Future<void> play() async => playingC.add(true);
  @override
  Future<void> pause() async => playingC.add(false);
  @override
  Future<void> seek(Duration position) async => seeks.add(position);
  @override
  Future<void> setVolume(double volume) async {}
  @override
  Future<void> dispose() async => disposed = true;
}

Future<void> pump() => Future<void>.delayed(Duration.zero);

void main() {
  Track track(String name, {String artist = '', String album = ''}) => Track(
        path: 'C:\\musik\\$name',
        modified: DateTime(2026, 11, 2),
        size: 10,
        artist: artist,
        album: album,
      );

  final songs = [
    track('c.mp3'),
    track('a.mp3'),
    track('b.mp3'),
  ];

  test('hanya format audio yang didukung', () {
    expect(isSupportedTrack('a.MP3'), isTrue);
    expect(isSupportedTrack('a.flac'), isTrue);
    expect(isSupportedTrack('a.opus'), isTrue);
    expect(isSupportedTrack('a.jpg'), isFalse);
    expect(isSupportedTrack('tanpa_ekstensi'), isFalse);
  });

  test('judul memakai nama file tanpa ekstensi bila tag kosong', () {
    expect(track('Lagu Satu.mp3').title, 'Lagu Satu');
    expect(
      Track(path: '/a/b.flac', modified: DateTime(2026), title: ' Asli ').title,
      'Asli',
    );
    expect(track('.mp3').title, '.mp3');
  });

  test('urutan lagu: judul tanpa beda huruf, path sebagai penentu', () {
    final list = [track('b.mp3'), track('A.mp3'), track('a.mp3')]
      ..sort(compareTracks);
    expect(list.map((t) => t.fileName), ['A.mp3', 'a.mp3', 'b.mp3']);
  });

  test('pencarian mencocokkan semua kata di judul, artis, atau album', () {
    final list = [
      track('x.mp3', artist: 'Tulus', album: 'Monokrom'),
      track('y.mp3', artist: 'Hindia', album: 'Menari'),
    ];
    expect(filterTracks(list, '').length, 2);
    expect(filterTracks(list, 'TULUS').single.fileName, 'x.mp3');
    expect(filterTracks(list, 'tulus mono').single.fileName, 'x.mp3');
    expect(filterTracks(list, 'tulus menari'), isEmpty);
  });

  test('lama lagu ditulis menit:detik atau jam:menit:detik', () {
    expect(formatDuration(const Duration(seconds: 187)), '3:07');
    expect(formatDuration(Duration.zero), '0:00');
    expect(formatDuration(const Duration(seconds: 3729)), '1:02:09');
  });

  test('daftar lagu bisa dikodekan datar lalu dibaca kembali', () {
    final list = [
      Track(
        path: 'C:\\musik\\a.mp3',
        modified: DateTime(2026, 11, 2),
        size: 5,
        title: 'Satu',
        artist: 'Aku',
        album: 'Album',
        durationMs: 61000,
      ),
    ];
    final back = decodeTracks(encodeTracks(list)).single;
    expect(back.path, list.single.path);
    expect(back.modified, list.single.modified);
    expect(back.size, 5);
    expect(back.title, 'Satu');
    expect(back.artist, 'Aku');
    expect(back.album, 'Album');
    expect(back.durationMs, 61000);
  });

  group('antrean putar', () {
    test('berjalan berurutan lalu berhenti di ujung', () {
      final q = PlayQueue()..load(songs, 0);
      expect(q.current!.fileName, 'c.mp3');
      expect(q.next()!.fileName, 'a.mp3');
      expect(q.next()!.fileName, 'b.mp3');
      expect(q.next(), isNull);
      expect(q.current!.fileName, 'b.mp3');
    });

    test('ulang semua kembali ke awal', () {
      final q = PlayQueue()
        ..repeat = RepeatMode.all
        ..load(songs, 2);
      expect(q.next()!.fileName, 'c.mp3');
      expect(q.previous()!.fileName, 'b.mp3');
    });

    test('ulang satu lagu hanya berlaku saat lagu selesai sendiri', () {
      final q = PlayQueue()
        ..repeat = RepeatMode.one
        ..load(songs, 0);
      expect(q.next(auto: true)!.fileName, 'c.mp3');
      expect(q.next()!.fileName, 'a.mp3');
    });

    test('sebelumnya di lagu pertama mengulang lagu itu', () {
      final q = PlayQueue()..load(songs, 0);
      expect(q.previous()!.fileName, 'c.mp3');
    });

    test('acak: lagu awal tetap pertama dan semua lagu muncul sekali', () {
      final q = PlayQueue()
        ..setShuffle(true, random: Random(1))
        ..load(songs, 1, random: Random(1));
      expect(q.current!.fileName, 'a.mp3');
      final seen = <String>[q.current!.fileName];
      for (var i = 0; i < 2; i++) {
        seen.add(q.next()!.fileName);
      }
      expect(seen.toSet(), {'a.mp3', 'b.mp3', 'c.mp3'});
      expect(q.next(), isNull);
    });

    test('mengubah acak tidak mengganti lagu yang sedang diputar', () {
      final q = PlayQueue()..load(songs, 2);
      q.setShuffle(true, random: Random(2));
      expect(q.current!.fileName, 'b.mp3');
      q.setShuffle(false);
      expect(q.current!.fileName, 'b.mp3');
      expect(q.previous()!.fileName, 'a.mp3');
    });

    test('antrean kosong tidak melempar', () {
      final q = PlayQueue()..load(const [], 0);
      expect(q.current, isNull);
      expect(q.next(), isNull);
      expect(q.previous(), isNull);
    });
  });

  group('pengontrol pemutar', () {
    late FakeEngine engine;
    late MusicController controller;

    setUp(() {
      engine = FakeEngine();
      controller = MusicController(engineFactory: () => engine);
    });
    tearDown(() => controller.dispose());

    test('memutar lagu yang dipilih dan menaruh daftar sebagai antrean',
        () async {
      await controller.playList(songs, 1);
      expect(engine.opened, ['C:\\musik\\a.mp3']);
      expect(controller.current!.fileName, 'a.mp3');
      expect(controller.playing, isTrue);
    });

    test('pemutar baru dibuat saat lagu pertama diputar', () async {
      var made = 0;
      final lazy = MusicController(engineFactory: () {
        made++;
        return FakeEngine();
      });
      addTearDown(lazy.dispose);
      expect(made, 0);
      await lazy.playList(songs, 0);
      await lazy.playList(songs, 1);
      expect(made, 1);
    });

    test('lagu selesai: lanjut ke berikutnya', () async {
      await controller.playList(songs, 0);
      engine.completedC.add(true);
      await pump();
      expect(engine.opened.last, 'C:\\musik\\a.mp3');
    });

    test('lagu terakhir selesai: berhenti, lalu putar mengulang lagu itu',
        () async {
      await controller.playList(songs, 2);
      engine.completedC.add(true);
      await pump();
      expect(controller.playing, isFalse);
      expect(engine.opened, ['C:\\musik\\b.mp3']);
      await controller.togglePlay();
      expect(engine.opened, ['C:\\musik\\b.mp3', 'C:\\musik\\b.mp3']);
    });

    test('ulang satu lagu memutar lagu yang sama lagi', () async {
      await controller.playList(songs, 0);
      controller
        ..cycleRepeat()
        ..cycleRepeat();
      expect(controller.repeat, RepeatMode.one);
      engine.completedC.add(true);
      await pump();
      expect(engine.opened, ['C:\\musik\\c.mp3', 'C:\\musik\\c.mp3']);
      controller.cycleRepeat();
      expect(controller.repeat, RepeatMode.off);
    });

    test('jeda dan putar', () async {
      await controller.playList(songs, 0);
      await controller.togglePlay();
      expect(controller.playing, isFalse);
      await controller.togglePlay();
      expect(controller.playing, isTrue);
    });

    test('sebelumnya: lewat 3 detik kembali ke awal lagu', () async {
      await controller.playList(songs, 1);
      engine.positionC.add(const Duration(seconds: 5));
      await controller.previous();
      expect(engine.seeks, [Duration.zero]);
      expect(controller.current!.fileName, 'a.mp3');

      engine.positionC.add(const Duration(seconds: 1));
      await controller.previous();
      expect(controller.current!.fileName, 'c.mp3');
    });

    test('file gagal dibuka: ada pesan, aplikasi tidak melempar', () async {
      engine.failOpen = true;
      await controller.playList(songs, 0);
      expect(controller.error, isNotNull);
      expect(controller.playing, isFalse);
      engine.failOpen = false;
      await controller.next();
      expect(controller.error, isNull);
    });

    test('pemutar gagal dibuat: ada pesan, aplikasi tidak melempar', () async {
      final broken = MusicController(
        engineFactory: () => throw StateError('tidak ada libmpv'),
      );
      addTearDown(broken.dispose);
      await broken.playList(songs, 0);
      expect(broken.error, isNotNull);
      expect(broken.current, isNull);
    });

    test('volume dibatasi 0 sampai 1', () {
      controller.setVolume(3);
      expect(controller.volume, 1);
      controller.setVolume(-1);
      expect(controller.volume, 0);
    });

    test('dispose menghentikan pemutar', () async {
      final own = FakeEngine();
      final other = MusicController(engineFactory: () => own);
      await other.playList(songs, 0);
      other.dispose();
      await pump();
      expect(own.disposed, isTrue);
    });
  });

  test('tag yang tidak terbaca tidak melempar', () {
    final tags = readTrackTags('${Directory.systemTemp.path}/tidak_ada.mp3');
    expect(tags.title, '');
    expect(tags.durationMs, 0);
  });

  test('pemindaian mencakup subfolder dan melewati folder tersembunyi',
      () async {
    final root = await Directory.systemTemp.createTemp('musik_');
    addTearDown(() => root.delete(recursive: true));
    final s = Platform.pathSeparator;
    for (final path in ['a.mp3', 'sub${s}b.flac', '.cache${s}c.mp3', 'd.txt']) {
      await File('${root.path}$s$path').create(recursive: true);
    }
    final result = await scanMusic(root.path);
    expect(result.tracks.map((t) => t.fileName).toSet(), {'a.mp3', 'b.flac'});
    // File kosong tidak punya tag, jadi judul dari nama file.
    expect(result.tracks.map((t) => t.title).toSet(), {'a', 'b'});
  });

  test('pemindaian memakai ulang tag file yang tidak berubah', () async {
    final root = await Directory.systemTemp.createTemp('musik_');
    addTearDown(() => root.delete(recursive: true));
    final file = File('${root.path}${Platform.pathSeparator}a.mp3')
      ..createSync();
    final stat = file.statSync();
    final known = encodeTracks([
      Track(
        path: file.path,
        modified: stat.modified,
        size: stat.size,
        title: 'Judul Tersimpan',
        artist: 'Artis',
        durationMs: 1000,
      ),
    ]);
    final result = await scanMusic(root.path, known: known);
    expect(result.tracks.single.title, 'Judul Tersimpan');
    expect(result.tracks.single.artist, 'Artis');

    // Ukuran berubah: tag dibaca ulang (file ini tidak punya tag).
    file.writeAsBytesSync([1, 2, 3]);
    final again = await scanMusic(root.path, known: known);
    expect(again.tracks.single.title, 'a');
  });

  test('pemindaian mengirim hasil bertahap lalu selesai', () async {
    final root = await Directory.systemTemp.createTemp('musik_');
    addTearDown(() => root.delete(recursive: true));
    for (var i = 0; i < 250; i++) {
      File('${root.path}${Platform.pathSeparator}f$i.mp3').createSync();
    }
    final batches = await scanMusicStream(root.path).toList();
    expect(batches.last.done, isTrue);
    expect(batches.length, greaterThan(2));
    expect(batches.fold<int>(0, (sum, b) => sum + b.tracks.length), 250);
  });

  test('folder yang tidak ada menghasilkan FileSystemException', () async {
    final missing = '${Directory.systemTemp.path}${Platform.pathSeparator}'
        'tidak_ada_${DateTime.now().microsecondsSinceEpoch}';
    await expectLater(
      scanMusic(missing),
      throwsA(isA<FileSystemException>()),
    );
  });

  test('indeks musik disimpan, dibaca kembali, dan kebal file rusak',
      () async {
    final dir = await Directory.systemTemp.createTemp('indeks_');
    addTearDown(() => dir.delete(recursive: true));
    final index = MusicIndex(dir);
    final list = [
      Track(
        path: 'C:\\musik\\a.mp3',
        modified: DateTime(2026, 11, 2),
        size: 3,
        title: 'Satu',
        artist: 'Aku',
        durationMs: 5000,
      ),
    ];
    expect(await index.load('C:\\musik'), isNull);

    await index.save('C:\\musik', list);
    final loaded = await index.load('C:\\musik');
    expect(loaded?.single.title, 'Satu');
    expect(loaded?.single.artist, 'Aku');
    expect(loaded?.single.durationMs, 5000);
    expect(await index.load('C:\\folder_lain'), isNull);

    for (final file in dir.listSync().whereType<File>()) {
      file.writeAsStringSync('bukan json');
    }
    expect(await index.load('C:\\musik'), isNull);
  });
}
