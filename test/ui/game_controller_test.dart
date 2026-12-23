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

  group('hint', () {
    test('fills the selected empty cell and counts the hint', () {
      controller.select(0, 2);
      controller.hint();

      expect(controller.board.valueAt(0, 2), solution.valueAt(0, 2));
      expect(controller.hintsUsed, 1);
    });

    test('corrects a wrong entry in the selected cell', () {
      controller.select(0, 2);
      controller.enter(1);
      controller.hint();

      expect(controller.board.valueAt(0, 2), solution.valueAt(0, 2));
      expect(controller.conflicts, isEmpty);
    });

    test('picks and selects a cell when none is selected', () {
      controller.hint();

      final cell = controller.selected!;
      expect(controller.isGiven(cell.row, cell.col), isFalse);
      expect(
        controller.board.valueAt(cell.row, cell.col),
        solution.valueAt(cell.row, cell.col),
      );
    });

    test('can finish the puzzle, then does nothing', () {
      final controller = _controllerFor(solution.withValue(0, 0, 0));
      addTearDown(controller.dispose);

      controller.hint();
      expect(controller.isWon, isTrue);
      expect(controller.hintsUsed, 1);

      controller.hint();
      expect(controller.hintsUsed, 1);
    });

    test('newGame resets the hint count', () {
      controller.hint();
      controller.newGame(Difficulty.easy);

      expect(controller.hintsUsed, 0);
      controller.pauseTimer();
    });
  });

  group('notes', () {
    setUp(() {
      controller.toggleNotesMode();
      controller.select(0, 2);
    });

    test('toggleNotesMode switches what enter does', () {
      expect(controller.notesMode, isTrue);

      controller.toggleNotesMode();
      expect(controller.notesMode, isFalse);
    });

    test('enter toggles pencil marks in an empty cell', () {
      controller.enter(1);
      controller.enter(2);
      expect(controller.pencilMarks.at(0, 2), [1, 2]);
      expect(controller.board.isEmptyAt(0, 2), isTrue);
      expect(controller.hasProgress, isTrue);

      controller.enter(1);
      expect(controller.pencilMarks.at(0, 2), [2]);
    });

    test('ignores pencil marks on givens and filled cells', () {
      controller.select(0, 0);
      controller.enter(1);
      expect(controller.pencilMarks.isEmpty, isTrue);

      controller.toggleNotesMode();
      controller.select(0, 2);
      controller.enter(4);
      controller.toggleNotesMode();
      controller.enter(1);
      expect(controller.pencilMarks.isEmpty, isTrue);
    });

    test(
      'placing a value clears matching marks in its row, column, and box',
      () {
        controller.enter(4);
        controller.select(0, 3);
        controller.enter(4);
        controller.enter(6);
        controller.select(8, 0);
        controller.enter(4);

        controller.toggleNotesMode();
        controller.select(0, 2);
        controller.enter(4);

        expect(controller.pencilMarks.at(0, 2), isEmpty);
        expect(controller.pencilMarks.at(0, 3), [6]);
        expect(controller.pencilMarks.at(8, 0), [4]);
      },
    );

    test('a hint also clears matching marks', () {
      controller.select(0, 3);
      controller.enter(4);
      controller.select(0, 2);

      controller.hint();

      expect(controller.board.valueAt(0, 2), 4);
      expect(controller.pencilMarks.at(0, 3), isEmpty);
    });

    test('erase clears marks in an empty cell', () {
      controller.enter(1);
      controller.enter(2);

      controller.erase();

      expect(controller.pencilMarks.isEmpty, isTrue);
    });

    test('newGame clears marks', () {
      controller.enter(1);

      controller.newGame(Difficulty.easy);

      expect(controller.pencilMarks.isEmpty, isTrue);
      controller.pauseTimer();
    });
  });

  group('loadSavedGame', () {
    final synced = SavedGame(
      puzzle: Puzzle(
        givens: puzzle,
        solution: solution,
        difficulty: Difficulty.hard,
      ),
      board: puzzle.withValue(0, 2, 4),
      elapsed: const Duration(minutes: 5),
      mistakes: 2,
    );

    test('switches to the saved game and clears the history', () {
      controller.select(0, 3);
      controller.enter(6);

      controller.loadSavedGame(synced);

      expect(controller.board, synced.board);
      expect(controller.puzzle.difficulty, Difficulty.hard);
      expect(controller.elapsed.value, const Duration(minutes: 5));
      expect(controller.mistakes, 2);
      expect(controller.canUndo, isFalse);
      expect(notifications, greaterThan(0));
    });

    test('keeps the timer running and the game paused as they were', () {
      controller.startTimer();
      controller.loadSavedGame(synced);
      expect(controller.isTimerRunning, isTrue);

      controller.pause();
      controller.loadSavedGame(synced);
      expect(controller.isPaused, isTrue);
      expect(controller.isTimerRunning, isFalse);
    });
  });

  group('undo and redo', () {
    test('start with nothing to undo or redo', () {
      expect(controller.canUndo, isFalse);
      expect(controller.canRedo, isFalse);
    });

    test('undo reverts values and selects the changed cell', () {
      controller.select(0, 2);
      controller.enter(4);
      controller.select(0, 3);
      controller.enter(6);
      controller.select(8, 0);

      controller.undo();
      expect(controller.board.valueAt(0, 3), 0);
      expect(controller.selected, (row: 0, col: 3));

      controller.undo();
      expect(controller.board, puzzle);
      expect(controller.canUndo, isFalse);
    });

    test('redo reapplies undone moves until a new move', () {
      controller.select(0, 2);
      controller.enter(4);
      controller.enter(1);

      controller.undo();
      controller.undo();
      controller.redo();
      expect(controller.board.valueAt(0, 2), 4);
      expect(controller.canRedo, isTrue);

      controller.enter(2);
      expect(controller.canRedo, isFalse);
      controller.redo();
      expect(controller.board.valueAt(0, 2), 2);
    });

    test('undo restores conflicts', () {
      controller.select(0, 2);
      controller.enter(3);
      expect(controller.conflicts, isNotEmpty);

      controller.undo();

      expect(controller.conflicts, isEmpty);
    });

    test('undo covers erases, notes, and hints', () {
      controller.select(0, 2);
      controller.toggleNotesMode();
      controller.enter(1);
      controller.enter(2);
      controller.erase();
      controller.toggleNotesMode();
      controller.hint();

      controller.undo();
      expect(controller.board.isEmptyAt(0, 2), isTrue);
      expect(controller.hintsUsed, 1);
      controller.undo();
      expect(controller.pencilMarks.at(0, 2), [1, 2]);
      controller.undo();
      expect(controller.pencilMarks.at(0, 2), [1]);
    });

    test('undo brings back notes cleared by placing a value', () {
      controller.select(0, 3);
      controller.toggleNotesMode();
      controller.enter(4);
      controller.toggleNotesMode();
      controller.select(0, 2);
      controller.enter(4);
      expect(controller.pencilMarks.at(0, 3), isEmpty);

      controller.undo();

      expect(controller.pencilMarks.at(0, 3), [4]);
    });

    test('does nothing while paused', () {
      controller.select(0, 2);
      controller.enter(4);
      controller.pause();

      expect(controller.canUndo, isFalse);
      controller.undo();

      expect(controller.board.valueAt(0, 2), 4);
      controller.resume();
      controller.pauseTimer();
    });

    test('newGame clears the history', () {
      controller.select(0, 2);
      controller.enter(4);

      controller.newGame(Difficulty.easy);

      expect(controller.canUndo, isFalse);
      controller.pauseTimer();
    });
  });

  group('mistakes', () {
    test('counts values that differ from the solution', () {
      controller.select(0, 2);
      controller.enter(1);
      controller.enter(4);
      controller.enter(1);

      expect(controller.mistakes, 2);
    });

    test('does not count erasing, notes, or hints', () {
      controller.select(0, 2);
      controller.toggleNotesMode();
      controller.enter(1);
      controller.toggleNotesMode();
      controller.erase();
      controller.hint();

      expect(controller.mistakes, 0);
    });

    test('undo does not take a mistake back', () {
      controller.select(0, 2);
      controller.enter(1);

      controller.undo();

      expect(controller.mistakes, 1);
    });

    test('newGame resets the count', () {
      controller.select(0, 2);
      controller.enter(1);

      controller.newGame(Difficulty.easy);

      expect(controller.mistakes, 0);
      controller.pauseTimer();
    });
  });

  group('pause', () {
    testWidgets('stops the timer until resumed', (tester) async {
      final controller = _controllerFor(puzzle);
      addTearDown(controller.dispose);
      controller.startTimer();
      await tester.pump(const Duration(seconds: 2));

      controller.pause();
      expect(controller.isPaused, isTrue);
      await tester.pump(const Duration(seconds: 5));
      expect(controller.elapsed.value, const Duration(seconds: 2));

      // Returning from the background must not undo the player's pause.
      controller.startTimer();
      expect(controller.isTimerRunning, isFalse);

      controller.resume();
      await tester.pump(const Duration(seconds: 1));
      expect(controller.elapsed.value, const Duration(seconds: 3));
      controller.pauseTimer();
    });

    test('ignores moves while paused', () {
      controller.select(0, 2);
      controller.pause();

      controller.enter(4);
      controller.hint();
      controller.select(1, 1);
      controller.moveSelection(1, 0);

      expect(controller.board, puzzle);
      expect(controller.hintsUsed, 0);
      expect(controller.selected, (row: 0, col: 2));
    });

    test('togglePause switches between paused and running', () {
      controller.togglePause();
      expect(controller.isPaused, isTrue);

      controller.togglePause();
      expect(controller.isPaused, isFalse);
      controller.pauseTimer();
    });

    test('does nothing once the puzzle is solved', () {
      final controller = _controllerFor(solution.withValue(0, 0, 0));
      addTearDown(controller.dispose);
      controller.hint();

      controller.pause();

      expect(controller.isPaused, isFalse);
    });

    test('newGame clears the pause', () {
      controller.pause();

      controller.newGame(Difficulty.easy);

      expect(controller.isPaused, isFalse);
      expect(controller.isTimerRunning, isTrue);
      controller.pauseTimer();
    });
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

    test('saves pencil marks', () {
      final controller = savingController(puzzle);

      controller.toggleNotesMode();
      controller.select(0, 2);
      controller.enter(4);

      expect(store.load()!.pencilMarks.at(0, 2), [4]);
    });

    test('saves the hint count', () {
      final controller = savingController(puzzle);

      controller.hint();

      expect(store.load()!.hintsUsed, 1);
    });

    test('saves the mistake count', () {
      final controller = savingController(puzzle);

      controller.select(0, 2);
      controller.enter(1);

      expect(store.load()!.mistakes, 1);
    });

    testWidgets('records the first solve as the best time', (tester) async {
      final controller = savingController(solution.withValue(0, 0, 0));
      controller.startTimer();
      await tester.pump(const Duration(seconds: 30));

      controller.select(0, 0);
      controller.enter(5);

      expect(controller.isNewBest, isTrue);
      expect(controller.bestTime, const Duration(seconds: 30));
      expect(store.bestTime(Difficulty.easy), const Duration(seconds: 30));
    });

    test('keeps a faster best time', () async {
      await store.saveBestTime(Difficulty.easy, Duration.zero);
      final controller = savingController(solution.withValue(0, 0, 0));
      controller.select(0, 0);

      controller.enter(5);

      expect(controller.isWon, isTrue);
      expect(controller.isNewBest, isFalse);
      expect(controller.bestTime, Duration.zero);
    });

    test('does not record a solve that used hints', () {
      final controller = savingController(solution.withValue(0, 0, 0));

      controller.hint();

      expect(controller.isWon, isTrue);
      expect(controller.isNewBest, isFalse);
      expect(store.bestTime(Difficulty.easy), isNull);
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
        hintsUsed: 3,
        mistakes: 2,
        pencilMarks: const PencilMarks.empty().toggled(0, 3, 6),
      );

      final controller = GameController.fromSavedGame(saved);
      addTearDown(controller.dispose);

      expect(controller.board, saved.board);
      expect(controller.puzzle.difficulty, Difficulty.medium);
      expect(controller.elapsed.value, const Duration(minutes: 2));
      expect(controller.hintsUsed, 3);
      expect(controller.mistakes, 2);
      expect(controller.pencilMarks.at(0, 3), [6]);
      expect(controller.conflicts, {(row: 0, col: 1), (row: 0, col: 2)});
      expect(controller.hasProgress, isTrue);
    });
  });
}
