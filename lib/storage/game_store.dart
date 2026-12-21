import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../game/game.dart';

/// Keeps the game in progress on the device between app launches.
class GameStore {
  GameStore(this._prefs);

  static const _key = 'saved_game';

  final SharedPreferences _prefs;

  /// Returns the saved game, or `null` if there is none or it can't be read.
  SavedGame? load() {
    final source = _prefs.getString(_key);
    if (source == null) return null;
    try {
      final json = jsonDecode(source);
      return json is Map<String, Object?> ? SavedGame.fromJson(json) : null;
    } on FormatException {
      return null;
    }
  }

  Future<void> save(SavedGame game) =>
      _prefs.setString(_key, jsonEncode(game.toJson()));

  Future<void> clear() => _prefs.remove(_key);
}
