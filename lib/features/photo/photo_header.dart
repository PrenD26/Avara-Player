import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

/// Judul bulan dan kontrol. Bentuknya mengikuti tema.
class PhotoHeader extends StatefulWidget {
  const PhotoHeader({
    super.key,
    required this.title,
    required this.search,
    required this.onSearch,
    required this.onPickFolder,
    required this.onRefresh,
    this.busy = false,
  });

  /// Membungkus judul ("November 2026" atau "Foto") agar ikut posisi gulir.
  final Widget Function(Widget Function(String title) builder) title;
  final TextEditingController search;
  final ValueChanged<String> onSearch;
  final VoidCallback onPickFolder;
  final VoidCallback? onRefresh;

  /// Menampilkan penanda kecil selagi folder dipindai di belakang.
  final bool busy;

  @override
  State<PhotoHeader> createState() => _PhotoHeaderState();
}

class _PhotoHeaderState extends State<PhotoHeader> {
  bool _searching = false;

  Widget _searchField({bool autofocus = false}) {
    final tokens = context.tokens;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(tokens.controlRadius),
      borderSide: BorderSide.none,
    );
    return TextField(
      controller: widget.search,
      autofocus: autofocus,
      onChanged: widget.onSearch,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        hintText: 'Cari nama file',
        isDense: true,
        filled: !tokens.isGlass,
        fillColor: const Color(0xFF1C1C20),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: border,
        enabledBorder: border,
        focusedBorder: border,
      ),
    );
  }

  Widget _button(IconData icon, String tooltip, VoidCallback? onPressed) {
    return Surface(
      padding: EdgeInsets.zero,
      child: IconButton(
        tooltip: tooltip,
        constraints: const BoxConstraints.tightFor(width: 46, height: 46),
        icon: Icon(icon, size: 20),
        onPressed: onPressed,
      ),
    );
  }

  void _closeSearch() {
    widget.search.clear();
    widget.onSearch('');
    setState(() => _searching = false);
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.tokens.isGlass;
    final showField = glass && (_searching || widget.search.text.isNotEmpty);

    return Padding(
      padding: glass
          ? const EdgeInsets.fromLTRB(24, 20, 20, 0)
          : const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
      child: Row(
        crossAxisAlignment:
            glass ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Expanded(
            child: widget.title((title) {
              final parts = title.split(' ');
              if (!glass || parts.length != 2) {
                return Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: glass ? 44 : 22,
                    fontWeight: glass ? FontWeight.w800 : FontWeight.w700,
                  ),
                );
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    parts[0],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 44,
                      height: 1.1,
                      letterSpacing: -1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    parts[1],
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              );
            }),
          ),
          const SizedBox(width: 12),
          if (widget.busy) ...[
            const Tooltip(
              message: 'Memindai folder',
              child: SizedBox(
                width: 46,
                height: 46,
                child: Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
          ],
          if (!glass) ...[
            SizedBox(width: 220, child: _searchField()),
            const SizedBox(width: 8),
          ] else if (showField) ...[
            SizedBox(
              width: 280,
              child: Surface(
                padding: EdgeInsets.zero,
                child: Row(
                  children: [
                    Expanded(child: _searchField(autofocus: true)),
                    IconButton(
                      tooltip: 'Tutup pencarian',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: _closeSearch,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
          ] else ...[
            _button(
              Icons.search,
              'Cari',
              () => setState(() => _searching = true),
            ),
            const SizedBox(width: 8),
          ],
          _button(Icons.refresh, 'Muat ulang', widget.onRefresh),
          const SizedBox(width: 8),
          _button(
            Icons.folder_open_outlined,
            'Pilih folder',
            widget.onPickFolder,
          ),
        ],
      ),
    );
  }
}
