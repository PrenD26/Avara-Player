import 'package:flutter/material.dart';

import 'core/app_shell.dart';
import 'core/app_theme.dart';
import 'core/settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await Settings.load();
  runApp(AvaraPlayerApp(settings: settings));
}

class AvaraPlayerApp extends StatelessWidget {
  const AvaraPlayerApp({super.key, required this.settings});

  final Settings settings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => MaterialApp(
        title: 'Avara Player',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(settings.style),
        home: AppShell(settings: settings),
      ),
    );
  }
}
