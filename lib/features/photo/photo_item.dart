/// Satu file foto di perangkat.
class PhotoItem {
  PhotoItem({required this.path, required this.modified, this.size = 0})
      : name = _fileName(path),
        nameLower = _fileName(path).toLowerCase();

  final String path;
  final DateTime modified;

  /// Ukuran file dalam byte (0 bila tidak diketahui).
  final int size;

  /// Nama file, dihitung sekali agar pencarian tidak mengulang kerja yang sama.
  final String name;
  final String nameLower;
}

String _fileName(String path) {
  final slash = path.lastIndexOf('/');
  final backslash = path.lastIndexOf('\\');
  return path.substring((slash > backslash ? slash : backslash) + 1);
}

/// Bentuk datar `[path, milidetik, ukuran, path, ...]` agar ringan dikirim
/// antar isolate dan mudah disimpan.
List<Object> encodePhotos(List<PhotoItem> photos) {
  final flat = <Object>[];
  for (final photo in photos) {
    flat
      ..add(photo.path)
      ..add(photo.modified.millisecondsSinceEpoch)
      ..add(photo.size);
  }
  return flat;
}

List<PhotoItem> decodePhotos(List<dynamic> flat) {
  return [
    for (var i = 0; i + 2 < flat.length; i += 3)
      PhotoItem(
        path: flat[i] as String,
        modified: DateTime.fromMillisecondsSinceEpoch(flat[i + 1] as int),
        size: flat[i + 2] as int,
      ),
  ];
}

const supportedPhotoExtensions = {'jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp'};

bool isSupportedPhoto(String path) {
  final dot = path.lastIndexOf('.');
  if (dot < 0) return false;
  return supportedPhotoExtensions.contains(
    path.substring(dot + 1).toLowerCase(),
  );
}

const _months = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

String monthLabel(DateTime date) => '${_months[date.month - 1]} ${date.year}';

class PhotoGroup {
  PhotoGroup(this.label, this.items);

  final String label;
  final List<PhotoItem> items;
}

/// Urutan tetap: tanggal terbaru dulu, lalu path.
int comparePhotos(PhotoItem a, PhotoItem b) {
  final byDate = b.modified.compareTo(a.modified);
  return byDate != 0 ? byDate : a.path.compareTo(b.path);
}

/// Saring berdasarkan nama file, urutkan terbaru dulu, kelompokkan per bulan.
/// Tanggal yang sama diurutkan menurut path agar urutannya selalu tetap.
/// Bila [sorted] true, [photos] sudah urut menurut [comparePhotos].
List<PhotoGroup> groupPhotos(
  Iterable<PhotoItem> photos, {
  String query = '',
  bool sorted = false,
}) {
  final needle = query.trim().toLowerCase();
  Iterable<PhotoItem> source = photos;
  if (needle.isNotEmpty) {
    source = source.where((p) => p.nameLower.contains(needle));
  }
  final matches = source.toList();
  if (!sorted) matches.sort(comparePhotos);

  final groups = <PhotoGroup>[];
  int? lastKey;
  for (final photo in matches) {
    final key = photo.modified.year * 12 + photo.modified.month;
    if (key != lastKey) {
      groups.add(PhotoGroup(monthLabel(photo.modified), []));
      lastKey = key;
    }
    groups.last.items.add(photo);
  }
  return groups;
}
