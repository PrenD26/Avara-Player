import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import 'photo_item.dart';

/// Satu foto di galeri. Nama file muncul saat kursor di atasnya.
class PhotoTile extends StatefulWidget {
  const PhotoTile({
    super.key,
    required this.photo,
    required this.onTap,
    this.large = false,
  });

  final PhotoItem photo;
  final VoidCallback onTap;
  final bool large;

  @override
  State<PhotoTile> createState() => _PhotoTileState();
}

class _PhotoTileState extends State<PhotoTile> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final decodeSize = widget.large ? 880 : 440;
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
                image: ResizeImage(
                  FileImage(File(widget.photo.path)),
                  width: decodeSize,
                  height: decodeSize,
                  policy: ResizeImagePolicy.fit,
                ),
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
                onTap: widget.onTap,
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
