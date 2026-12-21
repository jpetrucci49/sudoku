import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/game/game.dart';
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
}
