import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_theme.dart';
import 'photo_item.dart';

/// Penampil layar penuh. Panah kiri/kanan berpindah, Esc menutup.
class PhotoViewer extends StatefulWidget {
  const PhotoViewer({
    super.key,
    required this.photos,
    required this.initialIndex,
    this.placeholder,
  });

  final List<PhotoItem> photos;
  final int initialIndex;

  /// Pratinjau foto awal dari galeri, ditampilkan selagi foto penuh dimuat.
  final ImageProvider? placeholder;

  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> {
  late final PageController _pages =
      PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _precacheAround(_index);
    });
  }

  /// Sisi terpanjang hasil dekode: sekitar 1,5x layar, dibulatkan ke beberapa
  /// tingkat. Foto 24 MP tidak lagi didekode penuh (sekitar 96 MB) dan
  /// mengubah ukuran jendela tidak membuat foto didekode ulang terus-menerus.
  int _decodeSize(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final wanted = (max(screen.width, screen.height) * dpr * 1.5).round();
    for (final size in const [1280, 1792, 2304, 3072]) {
      if (wanted <= size) return size;
    }
    return 3072;
  }

  ImageProvider _full(int i, int size) {
    return ResizeImage(
      FileImage(File(widget.photos[i].path)),
      width: size,
      height: size,
      policy: ResizeImagePolicy.fit,
    );
  }

  /// Menyiapkan foto berikutnya agar perpindahan maju terasa instan. Hanya
  /// satu arah: menyiapkan dua foto sekaligus menambah puluhan MB saat foto
  /// dibuka.
  void _precacheAround(int center) {
    final next = center + 1;
    if (next >= widget.photos.length) return;
    final size = _decodeSize(context);
    unawaited(precacheImage(_full(next, size), context, onError: (_, __) {}));
  }

  void _go(int delta) {
    final target = _index + delta;
    if (target < 0 || target >= widget.photos.length) return;
    _pages.jumpToPage(target);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final decodeSize = _decodeSize(context);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _go(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _go(1),
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).maybePop(),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              PageView.builder(
                controller: _pages,
                itemCount: widget.photos.length,
                onPageChanged: (i) {
                  setState(() => _index = i);
                  _precacheAround(i);
                },
                itemBuilder: (context, i) => InteractiveViewer(
                  maxScale: 6,
                  child: Image(
                    image: _full(i, decodeSize),
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: double.infinity,
                    frameBuilder: (context, child, frame, immediate) {
                      if (frame != null || immediate) return child;
                      final placeholder =
                          i == widget.initialIndex ? widget.placeholder : null;
                      if (placeholder == null) {
                        return const Center(
                          child: SizedBox(
                            width: 28,
                            height: 28,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        );
                      }
                      return Image(
                        image: placeholder,
                        fit: BoxFit.contain,
                        width: double.infinity,
                        height: double.infinity,
                        gaplessPlayback: true,
                      );
                    },
                    errorBuilder: (_, __, ___) => const Center(
                      child: Text('Foto ini tidak bisa dibuka.'),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 16,
                left: 16,
                right: 16,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Surface(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Kembali',
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                        IconButton(
                          tooltip: 'Sebelumnya',
                          icon: const Icon(Icons.chevron_left),
                          onPressed: _index > 0 ? () => _go(-1) : null,
                        ),
                        IconButton(
                          tooltip: 'Berikutnya',
                          icon: const Icon(Icons.chevron_right),
                          onPressed: _index < widget.photos.length - 1
                              ? () => _go(1)
                              : null,
                        ),
                        Flexible(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              '${widget.photos[_index].name}  '
                              '${_index + 1}/${widget.photos.length}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
