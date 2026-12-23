import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudoku/game/game.dart';
import 'package:sudoku/storage/game_store.dart';
import 'package:sudoku/sync/progress.dart';

import '../game/fixtures.dart';

Future<GameStore> _storeWith(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return GameStore(await SharedPreferences.getInstance());
}

void main() {
  final saved = SavedGame(
    puzzle: Puzzle(
      givens: puzzle,
      solution: solution,
      difficulty: Difficulty.hard,
    ),
    board: puzzle.withValue(0, 2, 4),
    elapsed: const Duration(seconds: 42),
  );

  test('load returns null when nothing is saved', () async {
    final store = await _storeWith({});

    expect(store.load(), isNull);
  });

  test('save then load restores the game', () async {
    final store = await _storeWith({});

    await store.save(saved);
    final loaded = store.load()!;

    expect(loaded.board, saved.board);
    expect(loaded.elapsed, saved.elapsed);
    expect(loaded.puzzle.difficulty, Difficulty.hard);
  });

  test('clear removes the saved game', () async {
    final store = await _storeWith({});

    await store.save(saved);
    await store.clear();

    expect(store.load(), isNull);
  });

  test('keeps a best time for each difficulty', () async {
    final store = await _storeWith({});
    expect(store.bestTime(Difficulty.easy), isNull);

    await store.saveBestTime(Difficulty.easy, const Duration(seconds: 95));

    expect(store.bestTime(Difficulty.easy), const Duration(seconds: 95));
    expect(store.bestTime(Difficulty.hard), isNull);
  });

  test('best times survive clearing the saved game', () async {
    final store = await _storeWith({});
    await store.saveBestTime(Difficulty.medium, const Duration(minutes: 4));

    await store.clear();

    expect(store.bestTime(Difficulty.medium), const Duration(minutes: 4));
  });

  test('local changes are timestamped and notify listeners', () async {
    final store = await _storeWith({});
    var notifications = 0;
    store.addListener(() => notifications++);
    final before = DateTime.now().subtract(const Duration(seconds: 1));

    await store.save(saved);
    expect(store.progress.game!.board, saved.board);
    expect(store.progress.gameUpdatedAt.isAfter(before), isTrue);

    await store.saveBestTime(Difficulty.easy, const Duration(seconds: 70));
    await store.clear();

    expect(notifications, 3);
    expect(store.progress.game, isNull);
    expect(store.progress.gameUpdatedAt.isAfter(before), isTrue);
    expect(store.progress.bestTimes, {
      Difficulty.easy: const Duration(seconds: 70),
    });
  });

  test('applyProgress writes synced data without notifying', () async {
    final store = await _storeWith({});
    var notifications = 0;
    store.addListener(() => notifications++);
    final updatedAt = DateTime.utc(2026, 3, 4, 5, 6, 7);

    await store.applyProgress(
      Progress(
        game: saved,
        gameUpdatedAt: updatedAt,
        bestTimes: const {Difficulty.hard: Duration(minutes: 9)},
      ),
    );

    expect(notifications, 0);
    expect(store.load()!.board, saved.board);
    expect(store.progress.gameUpdatedAt, updatedAt);
    expect(store.bestTime(Difficulty.hard), const Duration(minutes: 9));
  });

  test('progress reports the epoch for a game never timestamped', () async {
    final store = await _storeWith({});

    expect(store.progress.game, isNull);
    expect(store.progress.gameUpdatedAt, DateTime.utc(1970));
  });

  test('load ignores data it cannot read', () async {
    expect((await _storeWith({'saved_game': 'not json'})).load(), isNull);
    expect((await _storeWith({'saved_game': '[1, 2]'})).load(), isNull);
    expect(
      (await _storeWith({'saved_game': '{"version": 99}'})).load(),
      isNull,
    );
  });
}
