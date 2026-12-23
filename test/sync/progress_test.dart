import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/game/game.dart';
import 'package:sudoku/sync/progress.dart';

import '../game/fixtures.dart';

SavedGame _game(Board board) => SavedGame(
  puzzle: Puzzle(
    givens: puzzle,
    solution: solution,
    difficulty: Difficulty.easy,
  ),
  board: board,
  elapsed: const Duration(seconds: 30),
);

void main() {
  final older = DateTime.utc(2026, 1, 1);
  final newer = DateTime.utc(2026, 6, 1);
  final gameA = _game(puzzle.withValue(0, 2, 4));
  final gameB = _game(puzzle.withValue(0, 3, 6));

  group('mergedWith', () {
    test('keeps the more recently changed game', () {
      final local = Progress(game: gameA, gameUpdatedAt: older);
      final remote = Progress(game: gameB, gameUpdatedAt: newer);

      expect(local.mergedWith(remote).game, same(gameB));
      expect(remote.mergedWith(local).game, same(gameB));
      expect(local.mergedWith(remote).gameUpdatedAt, newer);
    });

    test('keeps its own game on a tie', () {
      final local = Progress(game: gameA, gameUpdatedAt: newer);
      final remote = Progress(game: gameB, gameUpdatedAt: newer);

      expect(local.mergedWith(remote).game, same(gameA));
    });

    test('a newer cleared game wins over an older game', () {
      final local = Progress(game: gameA, gameUpdatedAt: older);
      final remote = Progress(gameUpdatedAt: newer);

      expect(local.mergedWith(remote).game, isNull);
    });

    test('keeps the fastest time for each difficulty', () {
      final local = Progress(
        bestTimes: const {
          Difficulty.easy: Duration(seconds: 90),
          Difficulty.hard: Duration(minutes: 20),
        },
      );
      final remote = Progress(
        bestTimes: const {
          Difficulty.easy: Duration(seconds: 80),
          Difficulty.medium: Duration(minutes: 5),
        },
      );

      expect(local.mergedWith(remote).bestTimes, {
        Difficulty.easy: const Duration(seconds: 80),
        Difficulty.medium: const Duration(minutes: 5),
        Difficulty.hard: const Duration(minutes: 20),
      });
    });
  });

  test('isSameAs compares game version and best times', () {
    final progress = Progress(
      game: gameA,
      gameUpdatedAt: newer,
      bestTimes: const {Difficulty.easy: Duration(seconds: 80)},
    );

    expect(
      progress.isSameAs(
        Progress(
          game: gameB,
          gameUpdatedAt: newer,
          bestTimes: const {Difficulty.easy: Duration(seconds: 80)},
        ),
      ),
      isTrue,
    );
    expect(
      progress.isSameAs(Progress(game: gameA, gameUpdatedAt: older)),
      isFalse,
    );
    expect(
      progress.isSameAs(
        Progress(
          gameUpdatedAt: newer,
          bestTimes: const {Difficulty.easy: Duration(seconds: 80)},
        ),
      ),
      isFalse,
    );
  });

  test('round-trips through JSON', () {
    final progress = Progress(
      game: gameA,
      gameUpdatedAt: newer,
      bestTimes: const {Difficulty.medium: Duration(minutes: 4)},
    );

    final restored = Progress.fromJson(progress.toJson());

    expect(restored.game!.board, gameA.board);
    expect(restored.gameUpdatedAt, newer);
    expect(restored.bestTimes, progress.bestTimes);
  });

  test('round-trips a cleared game', () {
    final restored = Progress.fromJson(Progress(gameUpdatedAt: newer).toJson());

    expect(restored.game, isNull);
    expect(restored.gameUpdatedAt, newer);
  });

  test('fromJson rejects malformed data', () {
    final json = Progress(game: gameA, gameUpdatedAt: newer).toJson();

    for (final bad in [
      {...json, 'version': 2},
      {...json, 'gameUpdatedAt': 'yesterday'},
      {...json, 'game': 'oops'},
      {
        ...json,
        'game': <String, Object?>{'version': 1},
      },
      {
        ...json,
        'bestTimes': {'expert': 10},
      },
      {
        ...json,
        'bestTimes': {'easy': -1},
      },
      <String, Object?>{},
    ]) {
      expect(
        () => Progress.fromJson(bad),
        throwsFormatException,
        reason: '$bad',
      );
    }
  });
}
