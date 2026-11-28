/// Satu file foto di perangkat.
class PhotoItem {
  const PhotoItem({required this.path, required this.modified});

  final String path;
  final DateTime modified;

  String get name => path.split(RegExp(r'[/\\]')).last;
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

/// Saring berdasarkan nama file, urutkan terbaru dulu, kelompokkan per bulan.
List<PhotoGroup> groupPhotos(List<PhotoItem> photos, {String query = ''}) {
  final needle = query.trim().toLowerCase();
  final matches = photos
      .where((p) => p.name.toLowerCase().contains(needle))
      .toList()
    ..sort((a, b) => b.modified.compareTo(a.modified));

  final groups = <PhotoGroup>[];
  for (final photo in matches) {
    final label = monthLabel(photo.modified);
    if (groups.isEmpty || groups.last.label != label) {
      groups.add(PhotoGroup(label, []));
    }
    groups.last.items.add(photo);
  }
  return groups;
}
