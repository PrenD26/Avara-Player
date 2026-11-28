import 'dart:async';
import 'dart:collection';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/settings.dart';
import 'gallery_layout.dart';
import 'photo_gallery.dart';
import 'photo_header.dart';
import 'photo_index.dart';
import 'photo_item.dart';
import 'photo_scanner.dart';
import 'photo_viewer.dart';

class PhotoPage extends StatefulWidget {
  const PhotoPage({
    super.key,
    required this.settings,
    required this.bottomInset,
  });

  final Settings settings;
  final double bottomInset;

  @override
  State<PhotoPage> createState() => _PhotoPageState();
}

class _PhotoPageState extends State<PhotoPage> {
  /// Foto yang sedang tampil, selalu urut menurut [comparePhotos].
  SplayTreeSet<PhotoItem> _sorted = SplayTreeSet(comparePhotos);
  List<PhotoGroup> _groups = const [];
  String _query = '';
  String? _message;
  bool _scanning = false;
  int _scanId = 0;
  StreamSubscription<ScanBatch>? _scanSub;
  Timer? _searchTimer;
  final _index = PhotoIndex.standard();
  final _search = TextEditingController();
  final _scroll = ScrollController();

  /// Indeks bulan yang sedang tampil di header. Hanya berubah saat bulan
  /// berganti, bukan setiap frame gulir.
  final _section = ValueNotifier<int>(0);
  List<double> _starts = const [];
  double _sectionProbe = 20;

  /// Tinggi header melayang pada tema Glass.
  static const _glassHeaderSpace = 112.0;

  /// Jeda setelah berhenti mengetik sebelum pencarian dijalankan.
  static const _searchDelay = Duration(milliseconds: 200);

  /// Jarak minimum antar pembaruan layar selagi pemindaian berjalan.
  static const _scanRefreshMillis = 400;

  @override
  void dispose() {
    unawaited(_scanSub?.cancel());
    _searchTimer?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toTop() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// Dihitung hanya saat foto atau kata kunci berubah, bukan di setiap build.
  void _regroup() {
    _groups = groupPhotos(_sorted, query: _query, sorted: true);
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

  @override
  void initState() {
    super.initState();
    final folder = widget.settings.photoFolder;
    if (folder != null) _scan(folder, useIndex: true);
  }

  Future<void> _pickFolder() async {
    try {
      final folder = await getDirectoryPath(confirmButtonText: 'Pilih folder');
      if (folder == null || !mounted) return;
      await widget.settings.setPhotoFolder(folder);
      if (mounted) await _scan(folder, useIndex: true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Folder tidak bisa dibuka. Coba lagi.')),
      );
    }
  }

  /// Memindai [folder]. Dengan [keep], foto yang sedang tampil dipertahankan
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
        _sorted = SplayTreeSet(comparePhotos);
        _regroup();
      }
    });

    if (useIndex) {
      final saved = await _index.load(folder);
      if (!mounted || id != _scanId) return;
      if (saved != null && saved.isNotEmpty) {
        final sorted = SplayTreeSet<PhotoItem>(comparePhotos)..addAll(saved);
        setState(() {
          _sorted = sorted;
          _regroup();
        });
      }
    }
    _listen(folder, id, keep: keep);
  }

  void _listen(String folder, int id, {required bool keep}) {
    final fresh = <PhotoItem>[];
    // Tanpa foto yang sudah tampil, hasil ditampilkan bertahap; bila tidak,
    // daftar lama diganti sekaligus di akhir agar layar tidak berkedip.
    final hadBefore = _sorted.isNotEmpty;
    final progressive = !hadBefore;
    final clock = Stopwatch()..start();

    _scanSub = scanPhotosStream(folder).listen(
      (batch) {
        if (!mounted || id != _scanId) return;
        fresh.addAll(batch.photos);
        if (progressive) _sorted.addAll(batch.photos);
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
            _sorted = SplayTreeSet(comparePhotos);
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
    List<PhotoItem> fresh,
    int skipped,
    int id, {
    required bool progressive,
  }) {
    // Saat bertahap, daftar sudah berisi semua hasil. Saat memakai indeks,
    // daftar lama diganti sekali di akhir agar tidak ada path ganda.
    final sorted = progressive
        ? null
        : (SplayTreeSet<PhotoItem>(comparePhotos)..addAll(fresh));
    setState(() {
      if (sorted != null) _sorted = sorted;
      _regroup();
      _scanning = false;
      if (fresh.isEmpty) {
        _message = skipped > 0
            ? 'Tidak ada foto yang bisa dibaca. Cek izin folder.'
            : 'Belum ada foto di folder ini.';
      }
    });
    // Jangan timpa indeks yang masih berguna dengan hasil kosong.
    if (fresh.isEmpty && skipped > 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || id != _scanId) return;
      unawaited(_index.save(folder, fresh));
    });
  }

  void _open(List<PhotoItem> ordered, int index, ImageProvider thumbnail) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PhotoViewer(
          photos: ordered,
          initialIndex: index,
          placeholder: thumbnail,
        ),
      ),
    );
  }

  Widget _emptyState(String text, {bool offerPicker = false}) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.photo_library_outlined,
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
    if (widget.settings.photoFolder == null) {
      return _emptyState(
        'Pilih folder untuk melihat fotomu.',
        offerPicker: true,
      );
    }
    final message = _message;
    if (message != null) return _emptyState(message, offerPicker: true);
    if (_groups.isEmpty) return _emptyState('Tidak ada foto yang cocok.');
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final glass = tokens.isGlass;
    final folder = widget.settings.photoFolder;
    final groups = _groups;

    return LayoutBuilder(
      builder: (context, constraints) {
        final metrics = GridMetrics(
          constraints.maxWidth - tokens.pagePadding * 2,
          tokens.tileGap,
        );
        final top = glass ? _glassHeaderSpace : 0.0;
        final starts = sectionStarts(
          [for (final g in groups) g.items.length],
          metrics,
          top,
        );
        final status = _status();

        final header = PhotoHeader(
          search: _search,
          onSearch: _onSearch,
          onPickFolder: _pickFolder,
          onRefresh: folder == null || _scanning
              ? null
              : () => _scan(folder, keep: true),
          busy: _scanning && _sorted.isNotEmpty,
          title: (builder) => ListenableBuilder(
            listenable: _scroll,
            builder: (context, _) {
              if (status != null) return builder('Foto');
              final offset = _scroll.hasClients ? _scroll.offset : 0.0;
              final index = sectionAt(starts, offset + (glass ? 100 : 20));
              return builder(groups[index].label);
            },
          ),
        );

        final content = status ??
            PhotoGallery(
              groups: groups,
              metrics: metrics,
              controller: _scroll,
              topInset: top,
              bottomInset: widget.bottomInset,
              onOpen: _open,
            );

        return Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.only(top: glass ? 0 : 84),
                child: content,
              ),
            ),
            if (glass)
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 140,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x99000000), Color(0x00000000)],
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(top: 0, left: 0, right: 0, child: header),
          ],
        );
      },
    );
  }
}
