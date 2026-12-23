import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudoku/game/game.dart';
import 'package:sudoku/storage/game_store.dart';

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

  test('load ignores data it cannot read', () async {
    expect((await _storeWith({'saved_game': 'not json'})).load(), isNull);
    expect((await _storeWith({'saved_game': '[1, 2]'})).load(), isNull);
    expect(
      (await _storeWith({'saved_game': '{"version": 99}'})).load(),
      isNull,
    );
  });
}
