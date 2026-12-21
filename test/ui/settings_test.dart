import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudoku/main.dart';
import 'package:sudoku/storage/settings_store.dart';
import 'package:sudoku/ui/game_screen.dart';
import 'package:sudoku/ui/settings.dart';

Future<SettingsStore> _emptyStore() async {
  SharedPreferences.setMockInitialValues({});
  return SettingsStore(await SharedPreferences.getInstance());
}

Brightness _brightness(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(GameScreen))).brightness;

void main() {
  group('SettingsController', () {
    test('starts from the saved theme mode', () async {
      final store = await _emptyStore();
      await store.saveThemeMode(ThemeMode.light);

      final settings = SettingsController(store: store);
      addTearDown(settings.dispose);

      expect(settings.themeMode, ThemeMode.light);
    });

    test('setThemeMode notifies and saves', () async {
      final store = await _emptyStore();
      final settings = SettingsController(store: store);
      addTearDown(settings.dispose);
      var notifications = 0;
      settings.addListener(() => notifications++);

      settings.setThemeMode(ThemeMode.dark);
      settings.setThemeMode(ThemeMode.dark);

      expect(settings.themeMode, ThemeMode.dark);
      expect(notifications, 1);
      expect(store.loadThemeMode(), ThemeMode.dark);
    });
  });

  testWidgets('the theme menu switches between light and dark', (tester) async {
    final settings = SettingsController();
    addTearDown(settings.dispose);
    await tester.pumpWidget(SudokuApp(settings: settings));

    // Tests run with a light platform brightness, so "System" is light.
    expect(_brightness(tester), Brightness.light);

    await tester.tap(find.byTooltip('Theme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(settings.themeMode, ThemeMode.dark);
    expect(_brightness(tester), Brightness.dark);

    await tester.tap(find.byTooltip('Theme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();

    expect(_brightness(tester), Brightness.light);
  });
}
