import 'dart:io';

import 'package:flutter/material.dart';

import '../features/music/music_page.dart';
import '../features/photo/photo_page.dart';
import '../features/video/video_page.dart';
import 'app_theme.dart';
import 'changelog_dialog.dart';
import 'settings.dart';
import 'update_dialog.dart';

/// Kerangka aplikasi: pindah menu dan ganti tema.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.settings});

  final Settings settings;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _labels = ['Foto', 'Video', 'Musik'];

  /// Ruang di bawah konten agar tidak tertutup dock pada tema Glass.
  static const _dockSpace = 96.0;

  int _index = 0;

  @override
  void initState() {
    super.initState();
    if (Platform.isWindows) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) checkForUpdate(context, silent: true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.tokens.isGlass;
    final pages = IndexedStack(
      index: _index,
      children: [
        PhotoPage(
          settings: widget.settings,
          bottomInset: glass ? _dockSpace : 0,
        ),
        const VideoPage(),
        MusicPage(
          settings: widget.settings,
          bottomInset: glass ? _dockSpace : 0,
        ),
      ],
    );
    final logo = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Image.asset(
        'assets/icon/avara_player.png',
        width: 36,
        height: 36,
        semanticLabel: 'Avara Player',
      ),
    );
    final tabs = [
      for (var i = 0; i < _labels.length; i++)
        _Tab(
          label: _labels[i],
          selected: i == _index,
          onPressed: () => setState(() => _index = i),
        ),
    ];
    final actions = [
      IconButton(
        tooltip: 'Pembaruan',
        icon: const Icon(Icons.history, size: 20),
        onPressed: () => showChangelog(context),
      ),
      IconButton(
        tooltip: glass ? 'Ganti ke tema Classic' : 'Ganti ke tema Glass',
        icon: const Icon(Icons.contrast, size: 20),
        onPressed: () => widget.settings
            .setStyle(glass ? AppStyle.classic : AppStyle.glass),
      ),
    ];
    // Glass: dock melayang. Classic: baris datar selebar jendela.
    final bar = glass
        ? Surface(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [logo, ...tabs, ...actions],
            ),
          )
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Row(
              children: [logo, ...tabs, const Spacer(), ...actions],
            ),
          );

    // Struktur pohon dibuat tetap (Stack > Column > Expanded) supaya state
    // halaman tidak hilang saat tema diganti.
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Column(
              children: [
                Expanded(child: pages),
                if (!glass) bar,
              ],
            ),
          ),
          if (glass)
            Positioned(
              left: 0,
              right: 0,
              bottom: 20,
              child: Center(child: bar),
            ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final glass = context.tokens.isGlass;
    final button = TextButton(
      style: TextButton.styleFrom(
        minimumSize: const Size(84, 48),
        foregroundColor: selected
            ? (glass ? Colors.black : Colors.white)
            : (glass ? Colors.white : const Color(0xFFA6A6AD)),
        backgroundColor: glass && selected ? Colors.white : null,
        textStyle: TextStyle(
          fontSize: 15,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
        ),
      ),
      onPressed: onPressed,
      child: Text(label),
    );
    return Semantics(
      selected: selected,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: glass
            ? button
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  button,
                  Container(
                    width: 40,
                    height: 2,
                    color: selected ? accentColor : Colors.transparent,
                  ),
                ],
              ),
      ),
    );
  }
}
