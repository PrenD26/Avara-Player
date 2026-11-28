import 'dart:async';
import 'dart:collection';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../../core/settings.dart';
import 'audio_engine.dart';
import 'media_kit_engine.dart';
import 'music_controller.dart';
import 'music_header.dart';
import 'music_index.dart';
import 'music_list.dart';
import 'music_player_bar.dart';
import 'music_scanner.dart';
import 'track.dart';

class MusicPage extends StatefulWidget {
  const MusicPage({
    super.key,
    required this.settings,
    required this.bottomInset,
    this.engineFactory,
  });

  final Settings settings;

  /// Ruang di bawah halaman agar tidak tertutup dock pada tema Glass.
  final double bottomInset;

  /// Untuk pengujian. Bawaannya pemutar `media_kit`.
  final AudioEngine Function()? engineFactory;

  @override
  State<MusicPage> createState() => _MusicPageState();
}

class _MusicPageState extends State<MusicPage> {
  /// Lagu yang sedang tampil, selalu urut menurut [compareTracks].
  SplayTreeSet<Track> _sorted = SplayTreeSet(compareTracks);
  List<Track> _visible = const [];
  String _query = '';
  String? _message;
  bool _scanning = false;
  int _scanId = 0;
  StreamSubscription<MusicScanBatch>? _scanSub;
  Timer? _searchTimer;
  late final MusicController _controller;
  final _index = MusicIndex.standard();
  final _search = TextEditingController();
  final _scroll = ScrollController();

  /// Jeda setelah berhenti mengetik sebelum pencarian dijalankan.
  static const _searchDelay = Duration(milliseconds: 200);

  /// Jarak minimum antar pembaruan layar selagi pemindaian berjalan.
  static const _scanRefreshMillis = 400;

  @override
  void initState() {
    super.initState();
    _controller = MusicController(
      engineFactory: widget.engineFactory ?? MediaKitEngine.new,
    );
    final folder = widget.settings.musicFolder;
    if (folder != null) _scan(folder, useIndex: true);
  }

  @override
  void dispose() {
    unawaited(_scanSub?.cancel());
    _searchTimer?.cancel();
    _search.dispose();
    _scroll.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _toTop() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// Dihitung hanya saat lagu atau kata kunci berubah, bukan di setiap build.
  void _regroup() {
    _visible = filterTracks(_sorted, _query);
  }

  void _onSearch(String value) {
    _searchTimer?.cancel();
    _searchTimer = Timer(_searchDelay, () {
      if (!mounted) return;
      _toTop();
      setState(() {
        _query = value;
        _regroup();
      });
    });
  }

  Future<void> _pickFolder() async {
    try {
      final folder = await getDirectoryPath(confirmButtonText: 'Pilih folder');
      if (folder == null || !mounted) return;
      await widget.settings.setMusicFolder(folder);
      if (mounted) await _scan(folder, useIndex: true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Folder tidak bisa dibuka. Coba lagi.')),
      );
    }
  }

  /// Memindai [folder]. Dengan [keep], daftar yang sedang tampil dipertahankan
  /// sampai pemindaian selesai (untuk muat ulang). Dengan [useIndex], daftar
  /// tersimpan dari pemindaian sebelumnya ditampilkan lebih dulu.
  Future<void> _scan(
    String folder, {
    bool keep = false,
    bool useIndex = false,
  }) async {
    final id = ++_scanId;
    unawaited(_scanSub?.cancel());
    _scanSub = null;
    if (!keep) _toTop();
    setState(() {
      _scanning = true;
      _message = null;
      if (!keep) {
        _sorted = SplayTreeSet(compareTracks);
        _regroup();
      }
    });

    if (useIndex) {
      final saved = await _index.load(folder);
      if (!mounted || id != _scanId) return;
      if (saved != null && saved.isNotEmpty) {
        final sorted = SplayTreeSet<Track>(compareTracks)..addAll(saved);
        setState(() {
          _sorted = sorted;
          _regroup();
        });
      }
    }
    _listen(folder, id, keep: keep);
  }

  void _listen(String folder, int id, {required bool keep}) {
    final fresh = <Track>[];
    // Tanpa lagu yang sudah tampil, hasil ditampilkan bertahap; bila tidak,
    // daftar lama diganti sekaligus di akhir agar layar tidak berkedip.
    final hadBefore = _sorted.isNotEmpty;
    final progressive = !hadBefore;
    final clock = Stopwatch()..start();

    _scanSub = scanMusicStream(folder, known: encodeTracks(_sorted)).listen(
      (batch) {
        if (!mounted || id != _scanId) return;
        fresh.addAll(batch.tracks);
        if (progressive) _sorted.addAll(batch.tracks);
        if (batch.done) {
          _finishScan(
            folder,
            fresh,
            batch.skippedFolders,
            id,
            progressive: progressive,
          );
        } else if (progressive &&
            clock.elapsedMilliseconds >= _scanRefreshMillis) {
          clock.reset();
          setState(_regroup);
        }
      },
      onError: (Object error) {
        if (!mounted || id != _scanId) return;
        final keepOld = keep && hadBefore;
        setState(() {
          _scanning = false;
          if (!keepOld) {
            _sorted = SplayTreeSet(compareTracks);
            _regroup();
            _message = 'Folder tidak bisa dibuka. Pilih folder lain.';
          }
        });
        if (keepOld) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Folder tidak bisa dibaca. Daftar lama tetap ditampilkan.',
              ),
            ),
          );
        }
      },
    );
  }

  void _finishScan(
    String folder,
    List<Track> fresh,
    int skipped,
    int id, {
    required bool progressive,
  }) {
    // Saat bertahap, daftar sudah berisi semua hasil. Saat memakai indeks,
    // daftar lama diganti sekali di akhir agar tidak ada path ganda.
    final sorted = progressive
        ? null
        : (SplayTreeSet<Track>(compareTracks)..addAll(fresh));
    setState(() {
      if (sorted != null) _sorted = sorted;
      _regroup();
      _scanning = false;
      if (fresh.isEmpty) {
        _message = skipped > 0
            ? 'Tidak ada lagu yang bisa dibaca. Cek izin folder.'
            : 'Belum ada lagu di folder ini.';
      }
    });
    // Jangan timpa indeks yang masih berguna dengan hasil kosong.
    if (fresh.isEmpty && skipped > 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || id != _scanId) return;
      unawaited(_index.save(folder, fresh));
    });
  }

  Widget _emptyState(String text, {bool offerPicker = false}) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.library_music_outlined,
            size: 48,
            color: Colors.white54,
          ),
          const SizedBox(height: 16),
          Text(text, textAlign: TextAlign.center),
          if (offerPicker) ...[
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _pickFolder,
              child: const Text('Pilih folder'),
            ),
          ],
        ],
      ),
    );
  }

  Widget? _status() {
    if (_scanning && _sorted.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (widget.settings.musicFolder == null) {
      return _emptyState(
        'Pilih folder untuk memutar musikmu.',
        offerPicker: true,
      );
    }
    final message = _message;
    if (message != null) return _emptyState(message, offerPicker: true);
    if (_visible.isEmpty) return _emptyState('Tidak ada lagu yang cocok.');
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final folder = widget.settings.musicFolder;
    final status = _status();

    return Column(
      children: [
        MusicHeader(
          count: folder == null || _sorted.isEmpty ? null : _visible.length,
          search: _search,
          onSearch: _onSearch,
          onPickFolder: _pickFolder,
          onRefresh: folder == null || _scanning
              ? null
              : () => _scan(folder, keep: true),
          busy: _scanning && _sorted.isNotEmpty,
        ),
        Expanded(
          child: status ??
              TrackList(
                tracks: _visible,
                controller: _controller,
                scroll: _scroll,
                onPlay: (index) => _controller.playList(_visible, index),
              ),
        ),
        ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => _controller.current == null
              ? SizedBox(height: widget.bottomInset)
              : MusicPlayerBar(
                  controller: _controller,
                  bottomInset: widget.bottomInset,
                ),
        ),
      ],
    );
  }
}
