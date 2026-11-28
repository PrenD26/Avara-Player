/// Ukuran galeri. Dihitung sendiri agar judul bulan di header bisa mengikuti
/// posisi gulir.
library;

const maxTileExtent = 220.0;
const monthLabelHeight = 64.0;

class GridMetrics {
  const GridMetrics._(this.columns, this.tile, this.gap);

  factory GridMetrics(double width, double gap) {
    var columns = (width / (maxTileExtent + gap)).ceil();
    if (columns < 2) columns = 2;
    final tile = (width - gap * (columns - 1)) / columns;
    return GridMetrics._(columns, tile < 1 ? 1 : tile, gap);
  }

  final int columns;
  final double tile;
  final double gap;

  /// Jumlah foto kecil di samping foto besar (dua baris).
  int get sideCount => (columns - 2) * 2;

  /// Foto besar hanya dipakai bila dua baris di sampingnya bisa terisi penuh.
  bool hasHero(int count) => columns >= 4 && count > sideCount;

  double get heroHeight => tile * 2 + gap;

  double _rows(int count) {
    if (count <= 0) return 0;
    final rows = (count + columns - 1) ~/ columns;
    return rows * tile + (rows - 1) * gap;
  }

  /// Tinggi foto satu bulan, tanpa label bulan.
  double bodyHeight(int count) {
    if (!hasHero(count)) return _rows(count);
    final rest = count - 1 - sideCount;
    return heroHeight + (rest > 0 ? gap + _rows(rest) : 0);
  }
}

/// Posisi awal tiap bulan. Bulan pertama tidak punya label karena namanya
/// sudah tampil di header.
List<double> sectionStarts(List<int> counts, GridMetrics metrics, double top) {
  final starts = <double>[];
  var y = top;
  for (var i = 0; i < counts.length; i++) {
    starts.add(y);
    y += (i == 0 ? 0 : monthLabelHeight) + metrics.bodyHeight(counts[i]);
  }
  return starts;
}

/// Indeks bulan yang sedang berada di posisi [position].
int sectionAt(List<double> starts, double position) {
  var index = 0;
  for (var i = 1; i < starts.length; i++) {
    if (starts[i] <= position) index = i;
  }
  return index;
}
