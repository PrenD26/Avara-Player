import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'update_dialog.dart';

/// Harus sama dengan versi di pubspec.yaml dan CHANGELOG.md.
const appVersion = '1.0.3';

Future<void> showChangelog(BuildContext context) {
  final text = rootBundle.loadString('CHANGELOG.md');
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Pembaruan (versi $appVersion)'),
      content: SizedBox(
        width: 520,
        child: FutureBuilder<String>(
          future: text,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text('Changelog tidak bisa dimuat.');
            }
            final data = snapshot.data;
            if (data == null) return const LinearProgressIndicator();
            return SingleChildScrollView(
              // Tanda heading Markdown dibuang agar enak dibaca.
              child: SelectableText(
                data.replaceAll(RegExp(r'^#+ ', multiLine: true), ''),
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(dialogContext).pop();
            checkForUpdate(context);
          },
          child: const Text('Cek pembaruan'),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );
}
