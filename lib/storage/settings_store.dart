import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps app preferences on the device between launches.
class SettingsStore {
  SettingsStore(this._prefs);

  static const _themeModeKey = 'theme_mode';

  final SharedPreferences _prefs;

  /// The saved theme mode, or [ThemeMode.system] if none is saved.
  ThemeMode loadThemeMode() =>
      ThemeMode.values.asNameMap()[_prefs.getString(_themeModeKey)] ??
      ThemeMode.system;

  Future<void> saveThemeMode(ThemeMode mode) =>
      _prefs.setString(_themeModeKey, mode.name);
}
