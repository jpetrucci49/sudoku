import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'storage/game_store.dart';
import 'ui/game_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = GameStore(await SharedPreferences.getInstance());
  runApp(SudokuApp(home: GameScreen(store: store)));
}

class SudokuApp extends StatelessWidget {
  const SudokuApp({super.key, this.home = const GameScreen()});

  final Widget home;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sudoku',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
      ),
      home: home,
    );
  }
}
