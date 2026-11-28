import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

/// Judul dan kontrol menu Musik. Bentuknya mengikuti tema.
class MusicHeader extends StatefulWidget {
  const MusicHeader({
    super.key,
    required this.count,
    required this.search,
    required this.onSearch,
    required this.onPickFolder,
    required this.onRefresh,
    this.busy = false,
  });

  /// Jumlah lagu yang tampil; `null` bila belum ada daftar.
  final int? count;
  final TextEditingController search;
  final ValueChanged<String> onSearch;
  final VoidCallback onPickFolder;
  final VoidCallback? onRefresh;

  /// Menampilkan penanda kecil selagi folder dipindai di belakang.
  final bool busy;

  @override
  State<MusicHeader> createState() => _MusicHeaderState();
}

class _MusicHeaderState extends State<MusicHeader> {
  bool _searching = false;

  /// `1234` menjadi `1.234`.
  static String _number(int value) => value.toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (_) => '.',
      );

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
        hintText: 'Cari judul, artis, album',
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

  Widget _title(bool glass) {
    final count = widget.count;
    final subtitle = count == null ? null : '${_number(count)} lagu';
    if (glass) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Musik',
            maxLines: 1,
            style: TextStyle(
              fontSize: 44,
              height: 1.1,
              letterSpacing: -1,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (subtitle != null)
            Text(
              subtitle,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        const Text(
          'Musik',
          maxLines: 1,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        if (subtitle != null) ...[
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: Color(0xFFA6A6AD)),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.tokens.isGlass;
    final showField = glass && (_searching || widget.search.text.isNotEmpty);

    return Padding(
      padding: glass
          ? const EdgeInsets.fromLTRB(24, 20, 20, 8)
          : const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
      child: Row(
        crossAxisAlignment:
            glass ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Expanded(child: _title(glass)),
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
            SizedBox(width: 240, child: _searchField()),
            const SizedBox(width: 8),
          ] else if (showField) ...[
            SizedBox(
              width: 300,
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
