import 'dart:math';

import 'package:flutter/foundation.dart';

import '../game/game.dart';

/// The game in progress: the puzzle, the player's entries, and the selected
/// cell. Widgets listen to it and call its methods to make moves.
class GameController extends ChangeNotifier {
  GameController({Difficulty difficulty = Difficulty.easy, Random? random})
    : _random = random ?? Random() {
    _start(generatePuzzle(difficulty, random: _random));
  }

  GameController.withPuzzle(Puzzle puzzle, {Random? random})
    : _random = random ?? Random() {
    _start(puzzle);
  }

  final Random _random;
  late Puzzle _puzzle;
  late Board _board;
  Cell? _selected;
  Set<Cell> _conflicts = const {};
  bool _isWon = false;

  Puzzle get puzzle => _puzzle;

  /// The givens plus the player's entries.
  Board get board => _board;

  Cell? get selected => _selected;

  /// Cells whose value repeats in their row, column, or box.
  Set<Cell> get conflicts => _conflicts;

  bool get isWon => _isWon;

  /// Whether the player has entered any values on this puzzle.
  bool get hasProgress => _board.filledCount > _puzzle.givens.filledCount;

  bool isGiven(int row, int col) => !_puzzle.givens.isEmptyAt(row, col);

  void newGame(Difficulty difficulty) {
    _start(generatePuzzle(difficulty, random: _random));
    notifyListeners();
  }

  void select(int row, int col) {
    _selected = (row: row, col: col);
    notifyListeners();
  }

  /// Moves the selection by the given offsets, stopping at the board edges.
  /// Selects the top-left cell if nothing is selected yet.
  void moveSelection(int rowDelta, int colDelta) {
    final current = _selected;
    if (current == null) {
      select(0, 0);
      return;
    }
    select(
      (current.row + rowDelta).clamp(0, Board.size - 1),
      (current.col + colDelta).clamp(0, Board.size - 1),
    );
  }

  /// Places [value] (1-9) in the selected cell. Does nothing if no cell is
  /// selected, the cell is a given, or the puzzle is already solved.
  void enter(int value) {
    RangeError.checkValueInInterval(value, 1, Board.size, 'value');
    _placeInSelected(value);
  }

  void erase() => _placeInSelected(Board.emptyCell);

  void _placeInSelected(int value) {
    final cell = _selected;
    if (cell == null || _isWon || isGiven(cell.row, cell.col)) return;
    if (_board.valueAt(cell.row, cell.col) == value) return;

    _board = _board.withValue(cell.row, cell.col, value);
    _conflicts = findConflicts(_board);
    _isWon = isSolved(_board);
    notifyListeners();
  }

  void _start(Puzzle puzzle) {
    _puzzle = puzzle;
    _board = puzzle.givens;
    _selected = null;
    _conflicts = const {};
    _isWon = false;
  }
}
