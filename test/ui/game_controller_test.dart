import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudoku/game/game.dart';
import 'package:sudoku/storage/game_store.dart';
import 'package:sudoku/ui/game_controller.dart';

import '../game/fixtures.dart';

GameController _controllerFor(Board givens) => GameController.withPuzzle(
  Puzzle(givens: givens, solution: solution, difficulty: Difficulty.easy),
);

void main() {
  late GameController controller;
  late int notifications;

  setUp(() {
    controller = _controllerFor(puzzle);
    notifications = 0;
    controller.addListener(() => notifications++);
  });

  tearDown(() => controller.dispose());

  test('starts on the givens with nothing selected', () {
    expect(controller.board, puzzle);
    expect(controller.selected, isNull);
    expect(controller.conflicts, isEmpty);
    expect(controller.isWon, isFalse);
    expect(controller.hasProgress, isFalse);
  });

  test('enter places a value in the selected empty cell', () {
    controller.select(0, 2);
    controller.enter(4);

    expect(controller.board.valueAt(0, 2), 4);
    expect(controller.hasProgress, isTrue);
    expect(notifications, 2);
  });

  test('enter does nothing without a selection', () {
    controller.enter(4);

    expect(controller.board, puzzle);
    expect(notifications, 0);
  });

  test('enter does nothing on a given cell', () {
    controller.select(0, 0);
    controller.enter(4);

    expect(controller.board.valueAt(0, 0), 5);
  });

  test('enter rejects values outside 1-9', () {
    controller.select(0, 2);
    expect(() => controller.enter(0), throwsRangeError);
    expect(() => controller.enter(10), throwsRangeError);
  });

  test('erase clears an entered value', () {
    controller.select(0, 2);
    controller.enter(4);
    controller.erase();

    expect(controller.board.isEmptyAt(0, 2), isTrue);
    expect(controller.hasProgress, isFalse);
  });

  test('tracks conflicts as values are entered and erased', () {
    controller.select(0, 2);
    controller.enter(3);

    expect(controller.conflicts, {(row: 0, col: 1), (row: 0, col: 2)});

    controller.erase();
    expect(controller.conflicts, isEmpty);
  });

  test('moveSelection starts at the top-left and stops at the edges', () {
    controller.moveSelection(0, 1);
    expect(controller.selected, (row: 0, col: 0));

    controller.moveSelection(-1, -1);
    expect(controller.selected, (row: 0, col: 0));

    controller.moveSelection(1, 1);
    expect(controller.selected, (row: 1, col: 1));
  });

  test('completing the solution wins and locks the board', () {
    final controller = _controllerFor(solution.withValue(0, 0, 0));
    addTearDown(controller.dispose);

    controller.select(0, 0);
    controller.enter(5);
    expect(controller.isWon, isTrue);

    controller.erase();
    expect(controller.board.valueAt(0, 0), 5);
  });

  test('a full board with conflicts is not a win', () {
    final controller = _controllerFor(solution.withValue(0, 0, 0));
    addTearDown(controller.dispose);

    controller.select(0, 0);
    controller.enter(3);

    expect(controller.board.isFull, isTrue);
    expect(controller.isWon, isFalse);
  });

  test('newGame starts a fresh puzzle at the chosen difficulty', () {
    final controller = GameController(random: Random(1));
    addTearDown(controller.dispose);
    controller.select(0, 0);

    controller.newGame(Difficulty.hard);

    expect(controller.puzzle.difficulty, Difficulty.hard);
    expect(controller.board, controller.puzzle.givens);
    expect(controller.selected, isNull);
  });

  group('timer', () {
    // testWidgets runs in a fake-time zone, so tester.pump advances the timer.
    testWidgets('counts seconds while running and stops when paused', (
      tester,
    ) async {
      final controller = _controllerFor(puzzle);
      addTearDown(controller.dispose);

      controller.startTimer();
      await tester.pump(const Duration(seconds: 3));
      expect(controller.elapsed.value, const Duration(seconds: 3));

      controller.pauseTimer();
      await tester.pump(const Duration(seconds: 5));
      expect(controller.elapsed.value, const Duration(seconds: 3));
      expect(controller.isTimerRunning, isFalse);
    });

    testWidgets('stops when the puzzle is solved', (tester) async {
      final controller = _controllerFor(solution.withValue(0, 0, 0));
      addTearDown(controller.dispose);
      controller.startTimer();
      await tester.pump(const Duration(seconds: 2));

      controller.select(0, 0);
      controller.enter(5);
      await tester.pump(const Duration(seconds: 5));

      expect(controller.elapsed.value, const Duration(seconds: 2));
      expect(controller.isTimerRunning, isFalse);

      controller.startTimer();
      expect(controller.isTimerRunning, isFalse);
    });

    testWidgets('newGame resets the time and restarts the timer', (
      tester,
    ) async {
      final controller = _controllerFor(puzzle);
      addTearDown(controller.dispose);
      controller.startTimer();
      await tester.pump(const Duration(seconds: 4));

      controller.newGame(Difficulty.easy);
      expect(controller.elapsed.value, Duration.zero);

      await tester.pump(const Duration(seconds: 1));
      expect(controller.elapsed.value, const Duration(seconds: 1));
      controller.pauseTimer();
    });
  });

  group('saving', () {
    late GameStore store;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      store = GameStore(await SharedPreferences.getInstance());
    });

    GameController savingController(Board givens) {
      final controller = GameController.withPuzzle(
        Puzzle(givens: givens, solution: solution, difficulty: Difficulty.easy),
        store: store,
      );
      addTearDown(controller.dispose);
      return controller;
    }

    test('saves after each move', () {
      final controller = savingController(puzzle);

      controller.select(0, 2);
      controller.enter(4);

      expect(store.load()!.board.valueAt(0, 2), 4);
    });

    testWidgets('saves the elapsed time when the timer pauses', (tester) async {
      final controller = savingController(puzzle);

      controller.startTimer();
      await tester.pump(const Duration(seconds: 9));
      controller.pauseTimer();

      expect(store.load()!.elapsed, const Duration(seconds: 9));
    });

    testWidgets('saves the elapsed time every 10 seconds while running', (
      tester,
    ) async {
      final controller = savingController(puzzle);

      controller.startTimer();
      await tester.pump(const Duration(seconds: 9));
      expect(store.load(), isNull);

      await tester.pump(const Duration(seconds: 1));
      expect(store.load()!.elapsed, const Duration(seconds: 10));
      controller.pauseTimer();
    });

    test('clears the save once the puzzle is solved', () {
      final controller = savingController(solution.withValue(0, 0, 0));
      controller.select(0, 0);
      controller.enter(3);
      expect(store.load(), isNotNull);

      controller.enter(5);

      expect(store.load(), isNull);
    });

    test('fromSavedGame restores the board, conflicts, and time', () {
      final saved = SavedGame(
        puzzle: Puzzle(
          givens: puzzle,
          solution: solution,
          difficulty: Difficulty.medium,
        ),
        board: puzzle.withValue(0, 2, 3),
        elapsed: const Duration(minutes: 2),
      );

      final controller = GameController.fromSavedGame(saved);
      addTearDown(controller.dispose);

      expect(controller.board, saved.board);
      expect(controller.puzzle.difficulty, Difficulty.medium);
      expect(controller.elapsed.value, const Duration(minutes: 2));
      expect(controller.conflicts, {(row: 0, col: 1), (row: 0, col: 2)});
      expect(controller.hasProgress, isTrue);
    });
  });
}
