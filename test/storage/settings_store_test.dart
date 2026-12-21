import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudoku/storage/settings_store.dart';

Future<SettingsStore> _storeWith(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return SettingsStore(await SharedPreferences.getInstance());
}

void main() {
  test('defaults to the system theme', () async {
    expect((await _storeWith({})).loadThemeMode(), ThemeMode.system);
  });

  test('saves and loads the theme mode', () async {
    final store = await _storeWith({});

    await store.saveThemeMode(ThemeMode.dark);

    expect(store.loadThemeMode(), ThemeMode.dark);
  });

  test('falls back to the system theme for unknown values', () async {
    final store = await _storeWith({'theme_mode': 'sepia'});

    expect(store.loadThemeMode(), ThemeMode.system);
  });
}
