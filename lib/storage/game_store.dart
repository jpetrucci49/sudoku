import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../game/game.dart';

/// Keeps the game in progress and the best time for each difficulty on the
/// device between app launches.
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

  /// The fastest recorded solve for [difficulty], or `null` if there is none.
  Duration? bestTime(Difficulty difficulty) {
    final seconds = _prefs.getInt(_bestTimeKey(difficulty));
    return seconds == null || seconds < 0 ? null : Duration(seconds: seconds);
  }

  Future<void> saveBestTime(Difficulty difficulty, Duration time) =>
      _prefs.setInt(_bestTimeKey(difficulty), time.inSeconds);

  static String _bestTimeKey(Difficulty difficulty) =>
      'best_time_${difficulty.name}';
}
