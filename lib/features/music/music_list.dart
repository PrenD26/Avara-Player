import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import 'music_controller.dart';
import 'track.dart';

/// Daftar lagu. Baris bertinggi tetap supaya gulir tetap ringan pada koleksi
/// besar.
class TrackList extends StatelessWidget {
  const TrackList({
    super.key,
    required this.tracks,
    required this.controller,
    required this.scroll,
    required this.onPlay,
  });

  final List<Track> tracks;
  final MusicController controller;
  final ScrollController scroll;
  final void Function(int index) onPlay;

  static const rowHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    final glass = context.tokens.isGlass;
    return Material(
      type: MaterialType.transparency,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showAlbum = constraints.maxWidth >= 760;
          return ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final currentPath = controller.current?.path;
              return ListView.builder(
                controller: scroll,
                itemExtent: rowHeight,
                padding: EdgeInsets.symmetric(horizontal: glass ? 16 : 24),
                itemCount: tracks.length,
                itemBuilder: (context, index) => _TrackRow(
                  track: tracks[index],
                  number: index + 1,
                  selected: tracks[index].path == currentPath,
                  playing: controller.playing,
                  showAlbum: showAlbum,
                  onTap: () => onPlay(index),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _TrackRow extends StatelessWidget {
  const _TrackRow({
    required this.track,
    required this.number,
    required this.selected,
    required this.playing,
    required this.showAlbum,
    required this.onTap,
  });

  final Track track;
  final int number;
  final bool selected;
  final bool playing;
  final bool showAlbum;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const dim = Color(0xFFA6A6AD);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            SizedBox(
              width: 40,
              child: Center(
                child: selected
                    ? Icon(
                        playing ? Icons.graphic_eq : Icons.music_note,
                        size: 18,
                        color: accentColor,
                      )
                    : Text(
                        '$number',
                        style:
                            const TextStyle(fontSize: 13, color: Colors.white38),
                      ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 5,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? accentColor : null,
                    ),
                  ),
                  if (track.artist.isNotEmpty)
                    Text(
                      track.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: dim),
                    ),
                ],
              ),
            ),
            if (showAlbum) ...[
              const SizedBox(width: 16),
              Expanded(
                flex: 3,
                child: Text(
                  track.album,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: dim),
                ),
              ),
            ],
            SizedBox(
              width: 64,
              child: Text(
                track.durationMs > 0
                    ? formatDuration(Duration(milliseconds: track.durationMs))
                    : '',
                textAlign: TextAlign.end,
                style: const TextStyle(fontSize: 13, color: dim),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
