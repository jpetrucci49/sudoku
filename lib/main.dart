import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'storage/game_store.dart';
import 'storage/settings_store.dart';
import 'ui/game_screen.dart';
import 'ui/settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(
    SudokuApp(
      home: GameScreen(store: GameStore(prefs)),
      settings: SettingsController(store: SettingsStore(prefs)),
    ),
  );
}

class SudokuApp extends StatefulWidget {
  const SudokuApp({super.key, this.home = const GameScreen(), this.settings});

  final Widget home;

  /// Uses these settings instead of unsaved defaults. The caller keeps
  /// ownership and must dispose them.
  final SettingsController? settings;

  @override
  State<SudokuApp> createState() => _SudokuAppState();
}

class _SudokuAppState extends State<SudokuApp> {
  late final SettingsController _settings =
      widget.settings ?? SettingsController();

  @override
  void dispose() {
    if (widget.settings == null) _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SettingsScope(
      notifier: _settings,
      child: ListenableBuilder(
        listenable: _settings,
        builder: (context, _) => MaterialApp(
          title: 'Sudoku',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(colorSchemeSeed: Colors.indigo),
          darkTheme: ThemeData(
            colorSchemeSeed: Colors.indigo,
            brightness: Brightness.dark,
          ),
          themeMode: _settings.themeMode,
          home: widget.home,
        ),
      ),
    );
  }
}
