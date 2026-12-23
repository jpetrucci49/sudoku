import 'package:flutter/foundation.dart';

import '../game/game.dart';

/// Everything that syncs between devices: the game in progress and the best
/// time for each difficulty.
@immutable
class Progress {
  Progress({this.game, DateTime? gameUpdatedAt, this.bestTimes = const {}})
    : gameUpdatedAt = gameUpdatedAt ?? _never;

  /// Reads progress written by [toJson]. Throws a [FormatException] if the
  /// data is malformed.
  factory Progress.fromJson(Map<String, Object?> json) {
    if (json case {
      'version': _version,
      'gameUpdatedAt': final String updatedAtSource,
      'bestTimes': final Map<String, Object?> bestTimesJson,
    }) {
      final gameJson = json['game'];
      if (gameJson != null && gameJson is! Map<String, Object?>) {
        throw const FormatException('Invalid game');
      }
      final bestTimes = <Difficulty, Duration>{};
      for (final MapEntry(:key, :value) in bestTimesJson.entries) {
        final difficulty = Difficulty.values.asNameMap()[key];
        if (difficulty == null || value is! int || value < 0) {
          throw const FormatException('Invalid best time');
        }
        bestTimes[difficulty] = Duration(seconds: value);
      }
      return Progress(
        game: gameJson == null
            ? null
            : SavedGame.fromJson(gameJson as Map<String, Object?>),
        gameUpdatedAt: DateTime.parse(updatedAtSource),
        bestTimes: bestTimes,
      );
    }
    throw const FormatException('Invalid progress');
  }

  static const _version = 1;
  static final _never = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

  /// The game in progress, or `null` if there is none, such as after a win.
  final SavedGame? game;

  /// When [game] last changed, including being cleared.
  final DateTime gameUpdatedAt;

  final Map<Difficulty, Duration> bestTimes;

  /// Combines progress from two devices. The more recently changed game wins,
  /// keeping this one on a tie, and each difficulty keeps the faster time.
  Progress mergedWith(Progress other) {
    final useOther = other.gameUpdatedAt.isAfter(gameUpdatedAt);
    return Progress(
      game: useOther ? other.game : game,
      gameUpdatedAt: useOther ? other.gameUpdatedAt : gameUpdatedAt,
      bestTimes: _fastest(bestTimes, other.bestTimes),
    );
  }

  /// Whether [other] has the same game version and best times.
  bool isSameAs(Progress other) =>
      gameUpdatedAt.isAtSameMomentAs(other.gameUpdatedAt) &&
      (game == null) == (other.game == null) &&
      mapEquals(bestTimes, other.bestTimes);

  Map<String, Object?> toJson() => {
    'version': _version,
    'game': game?.toJson(),
    'gameUpdatedAt': gameUpdatedAt.toUtc().toIso8601String(),
    'bestTimes': {
      for (final MapEntry(:key, :value) in bestTimes.entries)
        key.name: value.inSeconds,
    },
  };

  static Map<Difficulty, Duration> _fastest(
    Map<Difficulty, Duration> a,
    Map<Difficulty, Duration> b,
  ) => {
    for (final difficulty in Difficulty.values)
      difficulty: ?_min(a[difficulty], b[difficulty]),
  };

  static Duration? _min(Duration? a, Duration? b) {
    if (a == null) return b;
    if (b == null) return a;
    return a < b ? a : b;
  }
}
