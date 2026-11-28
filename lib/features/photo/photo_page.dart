import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/settings.dart';
import 'gallery_layout.dart';
import 'photo_gallery.dart';
import 'photo_header.dart';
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
  List<PhotoItem> _photos = const [];
  String _query = '';
  String? _message;
  bool _loading = false;
  int _scanId = 0;
  final _search = TextEditingController();
  final _scroll = ScrollController();

  /// Tinggi header melayang pada tema Glass.
  static const _glassHeaderSpace = 112.0;

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toTop() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _onSearch(String value) {
    _toTop();
    setState(() => _query = value);
  }

  @override
  void initState() {
    super.initState();
    final folder = widget.settings.photoFolder;
    if (folder != null) _scan(folder);
  }

  Future<void> _pickFolder() async {
    final folder = await getDirectoryPath(confirmButtonText: 'Pilih folder');
    if (folder == null || !mounted) return;
    await widget.settings.setPhotoFolder(folder);
    if (mounted) await _scan(folder);
  }

  Future<void> _scan(String folder) async {
    final id = ++_scanId;
    _toTop();
    setState(() {
      _loading = true;
      _message = null;
      _photos = const [];
    });
    try {
      final result = await scanPhotos(
        folder,
        isCancelled: () => !mounted || id != _scanId,
      );
      if (!mounted || id != _scanId) return;
      setState(() {
        _photos = result.photos;
        _loading = false;
        if (result.photos.isEmpty) {
          _message = result.skippedFolders > 0
              ? 'Tidak ada foto yang bisa dibaca. Cek izin folder.'
              : 'Belum ada foto di folder ini.';
        }
      });
    } on FileSystemException {
      if (!mounted || id != _scanId) return;
      setState(() {
        _loading = false;
        _message = 'Folder tidak bisa dibuka. Pilih folder lain.';
      });
    }
  }

  void _open(List<PhotoItem> ordered, int index) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PhotoViewer(photos: ordered, initialIndex: index),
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

  Widget? _status(List<PhotoGroup> groups) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (widget.settings.photoFolder == null) {
      return _emptyState(
        'Pilih folder untuk melihat fotomu.',
        offerPicker: true,
      );
    }
    final message = _message;
    if (message != null) return _emptyState(message, offerPicker: true);
    if (groups.isEmpty) return _emptyState('Tidak ada foto yang cocok.');
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final glass = tokens.isGlass;
    final folder = widget.settings.photoFolder;
    final groups = groupPhotos(_photos, query: _query);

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
        final status = _status(groups);

        final header = PhotoHeader(
          search: _search,
          onSearch: _onSearch,
          onPickFolder: _pickFolder,
          onRefresh: folder == null || _loading ? null : () => _scan(folder),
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
