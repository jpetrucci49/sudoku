import 'dart:async';

import 'package:flutter/material.dart';

import '../storage/settings_store.dart';

/// App-wide preferences. Changes are saved to [SettingsStore] when given.
class SettingsController extends ChangeNotifier {
  SettingsController({SettingsStore? store})
    : _store = store,
      _themeMode = store?.loadThemeMode() ?? ThemeMode.system;

  final SettingsStore? _store;
  ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;

  void setThemeMode(ThemeMode mode) {
    if (mode == _themeMode) return;
    _themeMode = mode;
    final store = _store;
    if (store != null) unawaited(store.saveThemeMode(mode));
    notifyListeners();
  }
}

/// Makes a [SettingsController] available to every widget below it.
class SettingsScope extends InheritedNotifier<SettingsController> {
  const SettingsScope({
    super.key,
    required SettingsController super.notifier,
    required super.child,
  });

  static SettingsController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsScope>()!.notifier!;
}

/// An app bar button for choosing between the system, light, and dark themes.
class ThemeMenuButton extends StatelessWidget {
  const ThemeMenuButton({super.key});

  static const _labels = {
    ThemeMode.system: 'System',
    ThemeMode.light: 'Light',
    ThemeMode.dark: 'Dark',
  };

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final current = settings.themeMode;
    return PopupMenuButton<ThemeMode>(
      tooltip: 'Theme',
      icon: Icon(switch (current) {
        ThemeMode.system => Icons.brightness_auto_outlined,
        ThemeMode.light => Icons.light_mode_outlined,
        ThemeMode.dark => Icons.dark_mode_outlined,
      }),
      onSelected: settings.setThemeMode,
      itemBuilder: (context) => [
        for (final MapEntry(key: mode, value: label) in _labels.entries)
          CheckedPopupMenuItem(
            value: mode,
            checked: mode == current,
            child: Text(label),
          ),
      ],
    );
  }
}
