import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Harus sama dengan versi di pubspec.yaml dan CHANGELOG.md.
const appVersion = '1.0.1';

Future<void> showChangelog(BuildContext context) {
  final text = rootBundle.loadString('CHANGELOG.md');
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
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
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );
}
