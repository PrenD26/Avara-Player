import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import 'music_controller.dart';
import 'play_queue.dart';
import 'track.dart';

/// Bar pemutar di bawah daftar lagu. Classic: bar datar selebar jendela.
/// Glass: kartu kaca melayang di atas dock.
class MusicPlayerBar extends StatelessWidget {
  const MusicPlayerBar({
    super.key,
    required this.controller,
    required this.bottomInset,
  });

  final MusicController controller;

  /// Ruang di bawah bar agar tidak tertutup dock pada tema Glass.
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final glass = context.tokens.isGlass;
    final body = ListenableBuilder(
      listenable: controller,
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) => _Body(
          controller: controller,
          showVolume: constraints.maxWidth >= 720,
        ),
      ),
    );
    if (!glass) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 10),
        decoration: const BoxDecoration(
          color: Color(0xFF1C1C20),
          border: Border(top: BorderSide(color: Colors.white10)),
        ),
        child: body,
      );
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, bottomInset),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          // Tanpa blur: bar ini tidak berada di atas daftar dan sering
          // berubah (posisi lagu).
          child: Surface(
            blur: false,
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
            child: body,
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.controller, required this.showVolume});

  final MusicController controller;
  final bool showVolume;

  @override
  Widget build(BuildContext context) {
    final track = controller.current;
    const dim = Color(0xFFA6A6AD);
    final subtitle = [
      if (track != null && track.artist.isNotEmpty) track.artist,
      if (track != null && track.album.isNotEmpty) track.album,
    ].join(' · ');
    final error = controller.error;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track?.title ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    error ?? subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: error == null ? dim : Colors.redAccent,
                    ),
                  ),
                ],
              ),
            ),
            _Controls(controller: controller),
            Expanded(
              flex: 3,
              child: showVolume
                  ? Align(
                      alignment: Alignment.centerRight,
                      child: _Volume(controller: controller),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
        _SeekBar(controller: controller),
      ],
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.controller});

  final MusicController controller;

  @override
  Widget build(BuildContext context) {
    const off = Colors.white54;
    final repeat = controller.repeat;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: controller.shuffle ? 'Acak: hidup' : 'Acak: mati',
          icon: const Icon(Icons.shuffle, size: 20),
          color: controller.shuffle ? accentColor : off,
          onPressed: controller.toggleShuffle,
        ),
        IconButton(
          tooltip: 'Sebelumnya',
          icon: const Icon(Icons.skip_previous, size: 26),
          onPressed: controller.previous,
        ),
        IconButton.filled(
          tooltip: controller.playing ? 'Jeda' : 'Putar',
          iconSize: 28,
          icon: Icon(controller.playing ? Icons.pause : Icons.play_arrow),
          onPressed: controller.togglePlay,
        ),
        IconButton(
          tooltip: 'Berikutnya',
          icon: const Icon(Icons.skip_next, size: 26),
          onPressed: controller.next,
        ),
        IconButton(
          tooltip: switch (repeat) {
            RepeatMode.off => 'Ulangi: mati',
            RepeatMode.all => 'Ulangi: semua lagu',
            RepeatMode.one => 'Ulangi: satu lagu',
          },
          icon: Icon(
            repeat == RepeatMode.one ? Icons.repeat_one : Icons.repeat,
            size: 20,
          ),
          color: repeat == RepeatMode.off ? off : accentColor,
          onPressed: controller.cycleRepeat,
        ),
      ],
    );
  }
}

class _Volume extends StatelessWidget {
  const _Volume({required this.controller});

  final MusicController controller;

  @override
  Widget build(BuildContext context) {
    final volume = controller.volume;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          volume <= 0 ? Icons.volume_off : Icons.volume_up,
          size: 20,
          color: Colors.white54,
        ),
        SizedBox(
          width: 120,
          child: _slim(
            context,
            Slider(
              value: volume,
              onChanged: controller.setVolume,
            ),
          ),
        ),
      ],
    );
  }
}

/// Slider yang lebih tipis dari bawaan Material.
Widget _slim(BuildContext context, Widget slider) {
  return SliderTheme(
    data: SliderTheme.of(context).copyWith(
      trackHeight: 3,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
    ),
    child: slider,
  );
}

class _SeekBar extends StatefulWidget {
  const _SeekBar({required this.controller});

  final MusicController controller;

  @override
  State<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<_SeekBar> {
  /// Nilai 0..1 selama slider digeser; `null` bila tidak sedang digeser.
  double? _drag;

  @override
  Widget build(BuildContext context) {
    const timeStyle = TextStyle(fontSize: 12, color: Color(0xFFA6A6AD));
    final controller = widget.controller;
    return ValueListenableBuilder<Duration>(
      valueListenable: controller.duration,
      builder: (context, total, _) => ValueListenableBuilder<Duration>(
        valueListenable: controller.position,
        builder: (context, position, _) {
          final totalMs = total.inMilliseconds;
          final playedMs = totalMs <= 0 ? 0 : min(position.inMilliseconds, totalMs);
          final fraction = _drag ?? (totalMs <= 0 ? 0.0 : playedMs / totalMs);
          final shown = _drag == null
              ? position
              : Duration(milliseconds: (_drag! * totalMs).round());
          return Row(
            children: [
              SizedBox(
                width: 48,
                child: Text(formatDuration(shown), style: timeStyle),
              ),
              Expanded(
                child: _slim(
                  context,
                  Slider(
                    value: max(0.0, min(1.0, fraction)),
                    onChangeStart:
                        totalMs <= 0 ? null : (v) => setState(() => _drag = v),
                    onChanged:
                        totalMs <= 0 ? null : (v) => setState(() => _drag = v),
                    onChangeEnd: totalMs <= 0
                        ? null
                        : (v) {
                            setState(() => _drag = null);
                            controller.seek(
                              Duration(milliseconds: (v * totalMs).round()),
                            );
                          },
                  ),
                ),
              ),
              SizedBox(
                width: 48,
                child: Text(
                  formatDuration(total),
                  textAlign: TextAlign.end,
                  style: timeStyle,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
