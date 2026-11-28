import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

const _latestUrl =
    'https://api.github.com/repos/PrenD26/Avara-Player/releases/latest';
const _downloadPrefix =
    'https://github.com/prend26/avara-player/releases/download/';

class ReleaseInfo {
  const ReleaseInfo({
    required this.version,
    required this.notes,
    required this.url,
    required this.size,
    this.sha256Hex,
  });

  final String version;
  final String notes;
  final Uri url;
  final int size;

  /// Sidik jari file dari GitHub; bisa kosong pada rilis tertentu.
  final String? sha256Hex;
}

/// true bila [candidate] lebih baru daripada [current] (format X.Y.Z).
bool isNewerVersion(String candidate, String current) {
  List<int> parts(String v) =>
      v.split('.').map((p) => int.tryParse(p) ?? 0).toList();
  final a = parts(candidate);
  final b = parts(current);
  for (var i = 0; i < 3; i++) {
    final x = i < a.length ? a[i] : 0;
    final y = i < b.length ? b[i] : 0;
    if (x != y) return x > y;
  }
  return false;
}

/// Membaca jawaban GitHub. null bila rilis tidak punya installer yang sah.
ReleaseInfo? parseRelease(Object? json) {
  if (json is! Map) return null;
  final tag = json['tag_name'];
  final assets = json['assets'];
  if (tag is! String || assets is! List) return null;
  final version = tag.startsWith('v') ? tag.substring(1) : tag;
  if (!RegExp(r'^\d+\.\d+\.\d+$').hasMatch(version)) return null;

  for (final asset in assets) {
    if (asset is! Map) continue;
    final name = asset['name'];
    final link = asset['browser_download_url'];
    final size = asset['size'];
    if (name != 'AvaraPlayer-Setup-$version.exe') continue;
    if (link is! String || size is! int) continue;
    if (!link.toLowerCase().startsWith(_downloadPrefix)) continue;
    final digest = asset['digest'];
    final body = json['body'];
    return ReleaseInfo(
      version: version,
      notes: body is String ? body : '',
      url: Uri.parse(link),
      size: size,
      sha256Hex: digest is String && digest.startsWith('sha256:')
          ? digest.substring(7).toLowerCase()
          : null,
    );
  }
  return null;
}

Future<HttpClientResponse> _get(HttpClient client, Uri url) async {
  client.userAgent = 'AvaraPlayer';
  client.connectionTimeout = const Duration(seconds: 15);
  final request = await client.getUrl(url);
  final response =
      await request.close().timeout(const Duration(seconds: 30));
  if (response.statusCode != HttpStatus.ok) {
    throw HttpException('Kode ${response.statusCode}', uri: url);
  }
  return response;
}

Future<ReleaseInfo?> fetchLatestRelease() async {
  final client = HttpClient();
  try {
    final response = await _get(client, Uri.parse(_latestUrl));
    final text = await response
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 30));
    return parseRelease(jsonDecode(text));
  } finally {
    client.close(force: true);
  }
}

/// Mengunduh installer ke folder sementara dan memeriksa keutuhannya.
/// Menutup [client] dari luar akan membatalkan unduhan.
Future<File> downloadInstaller(
  ReleaseInfo release,
  HttpClient client,
  void Function(double progress) onProgress,
) async {
  final folder = await Directory.systemTemp.createTemp('avara_update_');
  final file = File(
    '${folder.path}${Platform.pathSeparator}'
    'AvaraPlayer-Setup-${release.version}.exe',
  );
  final response = await _get(client, release.url);
  var received = 0;
  final sink = file.openWrite();
  try {
    await sink.addStream(
      response.timeout(const Duration(seconds: 60)).map((chunk) {
        received += chunk.length;
        if (release.size > 0) {
          onProgress((received / release.size).clamp(0.0, 1.0));
        }
        return chunk;
      }),
    );
  } finally {
    await sink.close();
  }

  if (await file.length() != release.size) {
    throw const FileSystemException('Unduhan tidak lengkap');
  }
  final expected = release.sha256Hex;
  if (expected != null) {
    final actual = await sha256.bind(file.openRead()).first;
    if (actual.toString() != expected) {
      throw const FileSystemException('File unduhan rusak');
    }
  }
  return file;
}
