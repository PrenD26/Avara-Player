import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import 'gallery_layout.dart';
import 'photo_item.dart';
import 'photo_tile.dart';

/// Galeri per bulan: satu foto besar di awal bulan, sisanya kotak.
class PhotoGallery extends StatelessWidget {
  const PhotoGallery({
    super.key,
    required this.groups,
    required this.metrics,
    required this.controller,
    required this.topInset,
    required this.bottomInset,
    required this.onOpen,
  });

  final List<PhotoGroup> groups;
  final GridMetrics metrics;
  final ScrollController controller;
  final double topInset;
  final double bottomInset;
  final void Function(
    List<PhotoItem> ordered,
    int index,
    ImageProvider thumbnail,
  ) onOpen;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final ordered = [for (final g in groups) ...g.items];
    final slivers = <Widget>[
      SliverToBoxAdapter(child: SizedBox(height: topInset)),
    ];
    var offset = 0;

    for (var g = 0; g < groups.length; g++) {
      final items = groups[g].items;
      final start = offset;
      offset += items.length;

      Widget tile(int i, {bool large = false}) => PhotoTile(
            key: ValueKey(items[i].path),
            photo: items[i],
            extent: large ? metrics.heroHeight : metrics.tile,
            maxDecodeSize: large ? 1024 : 512,
            onTap: (thumbnail) => onOpen(ordered, start + i, thumbnail),
          );

      if (g > 0) {
        slivers.add(
          SliverToBoxAdapter(
            child: Container(
              height: monthLabelHeight,
              alignment: Alignment.bottomLeft,
              padding: EdgeInsets.fromLTRB(tokens.isGlass ? 24 : 0, 0, 0, 12),
              child: Text(
                groups[g].label,
                style: TextStyle(
                  fontSize: tokens.isGlass ? 28 : 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        );
      }

      var first = 0;
      if (metrics.hasHero(items.length)) {
        final perRow = metrics.columns - 2;
        first = 1 + metrics.sideCount;
        slivers.add(
          SliverToBoxAdapter(
            child: SizedBox(
              height: metrics.heroHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: metrics.heroHeight,
                    child: tile(0, large: true),
                  ),
                  for (var column = 0; column < perRow; column++) ...[
                    SizedBox(width: metrics.gap),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: tile(1 + column)),
                          SizedBox(height: metrics.gap),
                          Expanded(child: tile(1 + perRow + column)),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
        if (items.length > first) {
          slivers.add(
            SliverToBoxAdapter(child: SizedBox(height: metrics.gap)),
          );
        }
      }

      final skip = first;
      if (items.length > skip) {
        slivers.add(
          SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: metrics.columns,
              mainAxisSpacing: metrics.gap,
              crossAxisSpacing: metrics.gap,
            ),
            itemCount: items.length - skip,
            itemBuilder: (context, i) => tile(skip + i),
          ),
        );
      }
    }
    slivers.add(SliverToBoxAdapter(child: SizedBox(height: bottomInset)));

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
      child: CustomScrollView(controller: controller, slivers: slivers),
    );
  }
}
