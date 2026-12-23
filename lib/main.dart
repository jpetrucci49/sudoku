import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'storage/game_store.dart';
import 'storage/settings_store.dart';
import 'sync/supabase_sync_backend.dart';
import 'sync/sync_controller.dart';
import 'ui/game_screen.dart';
import 'ui/settings.dart';
import 'ui/sync.dart';

// Set with --dart-define-from-file=supabase.json; see supabase.json.example.
const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  // Keep the launch screen up while saved data loads. On web it stays in the
  // page until removed explicitly.
  FlutterNativeSplash.preserve(widgetsBinding: binding);
  final prefs = await SharedPreferences.getInstance();
  final store = GameStore(prefs);
  final sync = await _createSync(store);
  runApp(
    SudokuApp(
      home: GameScreen(store: store),
      settings: SettingsController(store: SettingsStore(prefs)),
      sync: sync,
    ),
  );
  FlutterNativeSplash.remove();
  sync?.start();
}

/// Returns `null`, leaving the app offline-only, if this build has no
/// Supabase settings or Supabase can't start.
Future<SyncController?> _createSync(GameStore store) async {
  if (_supabaseUrl.isEmpty || _supabaseKey.isEmpty) return null;
  try {
    final supabase = await Supabase.initialize(
      url: _supabaseUrl,
      publishableKey: _supabaseKey,
    );
    return SyncController(
      store: store,
      backend: SupabaseSyncBackend(supabase.client),
    );
  } on Exception catch (e) {
    debugPrint('Sync disabled: $e');
    return null;
  }
}

class SudokuApp extends StatefulWidget {
  const SudokuApp({
    super.key,
    this.home = const GameScreen(),
    this.settings,
    this.sync,
  });

  final Widget home;

  /// Uses these settings instead of unsaved defaults. The caller keeps
  /// ownership and must dispose them.
  final SettingsController? settings;

  /// Enables sync. The caller keeps ownership and must dispose it.
  final SyncController? sync;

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
    Widget app = SettingsScope(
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
    if (widget.sync case final sync?) {
      app = SyncScope(notifier: sync, child: app);
    }
    return app;
  }
}
