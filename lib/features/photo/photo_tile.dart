import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import 'photo_item.dart';

/// Sisi terpanjang hasil dekode untuk kotak berukuran [extent] (piksel logis).
/// Dibulatkan ke beberapa tingkat agar mengubah ukuran jendela tidak membuat
/// semua foto didekode ulang. Ada ruang ekstra 1,5x karena foto tidak persegi
/// dipotong ke kotak (BoxFit.cover).
///
/// [maxSize] membatasi hasil di layar high-DPI. Tanpa batas, layar 200% bisa
/// menahan beberapa kali lebih banyak piksel daripada yang terlihat.
int thumbnailDecodeSize(
  double extent,
  double devicePixelRatio, {
  int maxSize = 512,
}) {
  final dpr = devicePixelRatio > 1.5 ? 1.5 : devicePixelRatio;
  final wanted = extent * dpr * 1.5;
  for (final size in const [256, 384, 512, 768, 1024, 1536]) {
    if (wanted <= size) return size > maxSize ? maxSize : size;
  }
  return maxSize;
}

/// Pratinjau kecil sebuah foto. Dipakai galeri dan juga penampil sebagai
/// gambar sementara, jadi harus selalu dibuat dengan cara yang sama agar
/// cache gambarnya dipakai bersama.
ImageProvider thumbnailProvider(String path, int decodeSize) {
  return ResizeImage(
    FileImage(File(path)),
    width: decodeSize,
    height: decodeSize,
    policy: ResizeImagePolicy.fit,
  );
}

/// Satu foto di galeri. Nama file muncul saat kursor di atasnya.
class PhotoTile extends StatefulWidget {
  const PhotoTile({
    super.key,
    required this.photo,
    required this.extent,
    required this.onTap,
    this.maxDecodeSize = 512,
  });

  final PhotoItem photo;

  /// Sisi kotak dalam piksel logis, untuk menentukan ukuran dekode.
  final double extent;

  /// Batas sisi terpanjang hasil dekode; foto besar di awal bulan memakai 1024.
  final int maxDecodeSize;

  /// Dipanggil dengan pratinjau yang sedang tampil, agar penampil bisa
  /// memakainya sebagai gambar sementara.
  final void Function(ImageProvider thumbnail) onTap;

  @override
  State<PhotoTile> createState() => _PhotoTileState();
}

class _PhotoTileState extends State<PhotoTile> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final thumbnail = thumbnailProvider(
      widget.photo.path,
      thumbnailDecodeSize(
        widget.extent,
        MediaQuery.devicePixelRatioOf(context),
        maxSize: widget.maxDecodeSize,
      ),
    );
    final highlighted = _hovered || _focused;
    return ClipRRect(
      borderRadius: BorderRadius.circular(context.tokens.tileRadius),
      child: Semantics(
        button: true,
        label: widget.photo.name,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Color(0xFF1C1C20)),
            AnimatedScale(
              scale: highlighted ? 1.03 : 1,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              child: Image(
                // Didekode kecil agar hemat memori.
                image: thumbnail,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                frameBuilder: (context, child, frame, immediate) {
                  if (immediate) return child;
                  return AnimatedOpacity(
                    opacity: frame == null ? 0 : 1,
                    duration: const Duration(milliseconds: 200),
                    child: child,
                  );
                },
                errorBuilder: (_, __, ___) => const Center(
                  child: Icon(Icons.broken_image_outlined),
                ),
              ),
            ),
            if (highlighted)
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Surface(
                    blur: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Text(
                      widget.photo.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: () => widget.onTap(thumbnail),
                onHover: (value) => setState(() => _hovered = value),
                onFocusChange: (value) => setState(() => _focused = value),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
