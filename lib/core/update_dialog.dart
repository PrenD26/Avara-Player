import 'dart:io';

import 'package:flutter/material.dart';

import 'changelog_dialog.dart';
import 'update_service.dart';

bool _busy = false;

/// Cek versi baru. Bila [silent], hanya muncul saat ada pembaruan.
Future<void> checkForUpdate(BuildContext context, {bool silent = false}) async {
  if (_busy) return;
  _busy = true;
  try {
    ReleaseInfo? release;
    var failed = false;
    try {
      release = await fetchLatestRelease();
    } catch (_) {
      failed = true;
    }
    if (!context.mounted) return;

    if (release != null && isNewerVersion(release.version, appVersion)) {
      final found = release;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _UpdateDialog(release: found),
      );
    } else if (!silent) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            failed || release == null
                ? 'Pembaruan tidak bisa dicek. Periksa internet lalu coba lagi.'
                : 'Avara Player sudah versi terbaru.',
          ),
        ),
      );
    }
  } finally {
    _busy = false;
  }
}

class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog({required this.release});

  final ReleaseInfo release;

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  HttpClient? _client;
  double _progress = 0;
  String? _error;

  bool get _downloading => _client != null;

  Future<void> _update() async {
    final client = HttpClient();
    setState(() {
      _client = client;
      _progress = 0;
      _error = null;
    });
    try {
      final file = await downloadInstaller(widget.release, client, (value) {
        if (mounted && _client == client) setState(() => _progress = value);
      });
      // Dibatalkan saat file sedang diperiksa.
      if (!mounted || _client != client) return;
      await Process.start(
        file.path,
        ['/SILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/CLOSEAPPLICATIONS'],
        mode: ProcessStartMode.detached,
      );
      // Aplikasi ditutup agar file bisa ditimpa; installer membukanya lagi.
      exit(0);
    } catch (_) {
      if (!mounted || _client != client) return;
      setState(() {
        _client = null;
        _error = 'Pembaruan gagal. Coba lagi.';
      });
    } finally {
      client.close(force: true);
    }
  }

  void _close() {
    final client = _client;
    _client = null;
    client?.close(force: true);
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _client?.close(force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return PopScope(
      canPop: !_downloading,
      child: AlertDialog(
        title: Text('Versi ${widget.release.version} tersedia'),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  child: Text(
                    widget.release.notes
                        .replaceAll(RegExp(r'^#+ ', multiLine: true), ''),
                  ),
                ),
              ),
              if (_downloading) ...[
                const SizedBox(height: 16),
                LinearProgressIndicator(value: _progress),
                const SizedBox(height: 8),
                Text('Mengunduh ${(_progress * 100).round()}%'),
              ],
              if (error != null) ...[
                const SizedBox(height: 16),
                Text(error),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _close,
            child: Text(_downloading ? 'Batal' : 'Nanti'),
          ),
          FilledButton(
            onPressed: _downloading ? null : _update,
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }
}
