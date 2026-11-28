/// Satu file lagu di perangkat.
class Track {
  Track({
    required this.path,
    required this.modified,
    this.size = 0,
    String title = '',
    this.artist = '',
    this.album = '',
    this.durationMs = 0,
  })  : fileName = _fileName(path),
        title = title.trim().isEmpty ? _stem(_fileName(path)) : title.trim();

  final String path;
  final DateTime modified;

  /// Ukuran file dalam byte (0 bila tidak diketahui).
  final int size;

  /// Judul dari tag; bila kosong dipakai nama file tanpa ekstensi.
  final String title;
  final String artist;
  final String album;

  /// Lama lagu dalam milidetik (0 bila tidak diketahui).
  final int durationMs;
  final String fileName;

  /// Dihitung sekali dan hanya bila dibutuhkan, agar pencarian tidak mengulang
  /// kerja yang sama.
  late final String titleLower = title.toLowerCase();
  late final String searchKey =
      '$title $artist $album $fileName'.toLowerCase();
}

String _fileName(String path) {
  final slash = path.lastIndexOf('/');
  final backslash = path.lastIndexOf('\\');
  return path.substring((slash > backslash ? slash : backslash) + 1);
}

String _stem(String fileName) {
  final dot = fileName.lastIndexOf('.');
  return dot > 0 ? fileName.substring(0, dot) : fileName;
}

/// Jumlah nilai per lagu pada bentuk datar.
const trackFields = 7;

/// Bentuk datar `[path, milidetik ubah, ukuran, judul, artis, album, lama, ...]`
/// agar ringan dikirim antar isolate dan mudah disimpan.
List<Object> encodeTracks(Iterable<Track> tracks) {
  final flat = <Object>[];
  for (final track in tracks) {
    flat
      ..add(track.path)
      ..add(track.modified.millisecondsSinceEpoch)
      ..add(track.size)
      ..add(track.title)
      ..add(track.artist)
      ..add(track.album)
      ..add(track.durationMs);
  }
  return flat;
}

List<Track> decodeTracks(List<dynamic> flat) {
  return [
    for (var i = 0; i + trackFields <= flat.length; i += trackFields)
      Track(
        path: flat[i] as String,
        modified: DateTime.fromMillisecondsSinceEpoch(flat[i + 1] as int),
        size: flat[i + 2] as int,
        title: flat[i + 3] as String,
        artist: flat[i + 4] as String,
        album: flat[i + 5] as String,
        durationMs: flat[i + 6] as int,
      ),
  ];
}

const supportedTrackExtensions = {
  'mp3',
  'flac',
  'wav',
  'm4a',
  'aac',
  'ogg',
  'opus',
};

bool isSupportedTrack(String path) {
  final dot = path.lastIndexOf('.');
  if (dot < 0) return false;
  return supportedTrackExtensions.contains(
    path.substring(dot + 1).toLowerCase(),
  );
}

/// Urutan tetap: judul (tanpa membedakan huruf besar/kecil), lalu path.
int compareTracks(Track a, Track b) {
  final byTitle = a.titleLower.compareTo(b.titleLower);
  return byTitle != 0 ? byTitle : a.path.compareTo(b.path);
}

/// Menyaring menurut kata kunci. Semua kata harus ada di judul, artis, album,
/// atau nama file. Urutan [tracks] dipertahankan.
List<Track> filterTracks(Iterable<Track> tracks, String query) {
  final words = query
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();
  if (words.isEmpty) return tracks.toList();
  return [
    for (final track in tracks)
      if (words.every(track.searchKey.contains)) track,
  ];
}

/// `3:07`, atau `1:02:09` bila lebih dari satu jam.
String formatDuration(Duration value) {
  final total = value.inSeconds < 0 ? 0 : value.inSeconds;
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final seconds = (total % 60).toString().padLeft(2, '0');
  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:$seconds';
  }
  return '$minutes:$seconds';
}
