import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/settings.dart';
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

  Widget _header() {
    final folder = widget.settings.photoFolder;
    final controls = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 220,
          child: TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              hintText: 'Cari nama file',
              prefixIcon: Icon(Icons.search),
              isDense: true,
              border: InputBorder.none,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Muat ulang',
          icon: const Icon(Icons.refresh),
          onPressed: folder == null || _loading ? null : () => _scan(folder),
        ),
        FilledButton(
          onPressed: _pickFolder,
          child: const Text('Pilih folder'),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Align(
        alignment: Alignment.topRight,
        child: Surface(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: controls,
        ),
      ),
    );
  }

  Widget _gallery() {
    final tokens = context.tokens;
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (widget.settings.photoFolder == null) {
      return const Center(child: Text('Pilih folder untuk melihat fotomu.'));
    }
    if (_message != null) return Center(child: Text(_message!));

    final groups = groupPhotos(_photos, query: _query);
    if (groups.isEmpty) {
      return const Center(child: Text('Tidak ada foto yang cocok.'));
    }
    final ordered = [for (final g in groups) ...g.items];
    final slivers = <Widget>[
      // Pada tema Glass, galeri bergulir di bawah header yang melayang.
      if (tokens.isGlass) const SliverToBoxAdapter(child: SizedBox(height: 88)),
    ];
    var offset = 0;
    for (final group in groups) {
      final start = offset;
      offset += group.items.length;
      slivers.add(
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
            child: Text(
              group.label,
              style: TextStyle(
                fontSize: tokens.isGlass ? 32 : 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      );
      slivers.add(
        SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 220,
            mainAxisSpacing: tokens.tileGap,
            crossAxisSpacing: tokens.tileGap,
          ),
          itemCount: group.items.length,
          itemBuilder: (context, i) => _PhotoTile(
            key: ValueKey(group.items[i].path),
            photo: group.items[i],
            onTap: () => _open(ordered, start + i),
          ),
        ),
      );
    }
    slivers.add(
      SliverToBoxAdapter(child: SizedBox(height: widget.bottomInset)),
    );
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
      child: CustomScrollView(slivers: slivers),
    );
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.tokens.isGlass;
    return Stack(
      children: [
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.only(top: glass ? 0 : 88),
            child: _gallery(),
          ),
        ),
        Positioned(top: 0, left: 0, right: 0, child: _header()),
      ],
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({super.key, required this.photo, required this.onTap});

  final PhotoItem photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(context.tokens.tileRadius),
      child: Semantics(
        button: true,
        label: photo.name,
        child: Material(
          color: const Color(0xFF1C1C20),
          child: InkWell(
            onTap: onTap,
            child: Ink.image(
              // Didekode kecil agar hemat memori.
              image: ResizeImage(
                FileImage(File(photo.path)),
                width: 440,
                height: 440,
                policy: ResizeImagePolicy.fit,
              ),
              fit: BoxFit.cover,
              onImageError: (_, __) {},
            ),
          ),
        ),
      ),
    );
  }
}
