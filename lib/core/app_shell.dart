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
        const MusicPage(),
      ],
    );
    final bar = Surface(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Image.asset(
              'assets/icon/avara_player.png',
              width: 36,
              height: 36,
              semanticLabel: 'Avara Player',
            ),
          ),
          for (var i = 0; i < _labels.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(80, 48),
                  foregroundColor: i == _index
                      ? (glass ? Colors.black : accentColor)
                      : Colors.white70,
                  backgroundColor:
                      glass && i == _index ? Colors.white : null,
                ),
                onPressed: () => setState(() => _index = i),
                child: Text(_labels[i]),
              ),
            ),
          IconButton(
            tooltip: 'Pembaruan',
            icon: const Icon(Icons.history),
            onPressed: () => showChangelog(context),
          ),
          IconButton(
            tooltip: glass ? 'Ganti ke tema Classic' : 'Ganti ke tema Glass',
            icon: const Icon(Icons.contrast),
            onPressed: () => widget.settings
                .setStyle(glass ? AppStyle.classic : AppStyle.glass),
          ),
        ],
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
                if (!glass)
                  Padding(padding: const EdgeInsets.all(12), child: bar),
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
