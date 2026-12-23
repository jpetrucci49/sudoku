import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/game.dart';
import '../sync/progress.dart';

/// Keeps the game in progress and the best time for each difficulty on the
/// device between app launches.
///
/// Notifies listeners after each local change, but not when synced
/// [Progress] is applied, so sync can push local changes without echoing.
class GameStore extends ChangeNotifier {
  GameStore(this._prefs);

  static const _key = 'saved_game';
  static const _updatedAtKey = 'saved_game_updated_at';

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

  Future<void> save(SavedGame game) => _writeGame(game, DateTime.now());

  Future<void> clear() => _writeGame(null, DateTime.now());

  /// The fastest recorded solve for [difficulty], or `null` if there is none.
  Duration? bestTime(Difficulty difficulty) {
    final seconds = _prefs.getInt(_bestTimeKey(difficulty));
    return seconds == null || seconds < 0 ? null : Duration(seconds: seconds);
  }

  Future<void> saveBestTime(Difficulty difficulty, Duration time) {
    final done = _prefs.setInt(_bestTimeKey(difficulty), time.inSeconds);
    notifyListeners();
    return done;
  }

  /// The saved game and best times, with when the game last changed.
  Progress get progress {
    final updatedAt = _prefs.getInt(_updatedAtKey);
    return Progress(
      game: load(),
      gameUpdatedAt: updatedAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(updatedAt, isUtc: true),
      bestTimes: {
        for (final difficulty in Difficulty.values)
          difficulty: ?bestTime(difficulty),
      },
    );
  }

  /// Replaces the saved game and best times with synced [progress], without
  /// notifying listeners.
  Future<void> applyProgress(Progress progress) async {
    await Future.wait([
      _writeGame(progress.game, progress.gameUpdatedAt, notify: false),
      for (final difficulty in Difficulty.values)
        if (progress.bestTimes[difficulty] case final time?)
          _prefs.setInt(_bestTimeKey(difficulty), time.inSeconds),
    ]);
  }

  Future<void> _writeGame(
    SavedGame? game,
    DateTime updatedAt, {
    bool notify = true,
  }) {
    final done = Future.wait([
      game == null
          ? _prefs.remove(_key)
          : _prefs.setString(_key, jsonEncode(game.toJson())),
      _prefs.setInt(_updatedAtKey, updatedAt.millisecondsSinceEpoch),
    ]);
    if (notify) notifyListeners();
    return done;
  }

  static String _bestTimeKey(Difficulty difficulty) =>
      'best_time_${difficulty.name}';
}
