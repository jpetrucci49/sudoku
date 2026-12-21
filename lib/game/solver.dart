import 'dart:math';

import 'board.dart';

/// Solves [board] by backtracking, returning `null` if it has no solution.
///
/// Pass [random] to try candidates in random order, which yields a random
/// solution when the board has more than one (for example, an empty board).
Board? solve(Board board, {Random? random}) {
  final search = _Search.fromBoard(board);
  if (search == null) return null;
  Board? solution;
  search.run(
    random: random,
    onSolution: (cells) {
      solution = Board(cells);
      return true;
    },
  );
  return solution;
}

/// Counts the solutions of [board], stopping early once [limit] is reached.
///
/// A well-formed puzzle has exactly one solution, so the default limit of 2 is
/// enough to tell unique puzzles apart from ambiguous ones.
int countSolutions(Board board, {int limit = 2}) {
  final search = _Search.fromBoard(board);
  if (search == null) return 0;
  var count = 0;
  search.run(onSolution: (_) => ++count >= limit);
  return count;
}

/// Backtracking state that tracks the digits used in each row, column, and
/// box as bitmasks, where bit `d` is set when digit `d` is present.
class _Search {
  _Search._(this._cells, this._rows, this._cols, this._boxes);

  /// Returns `null` if [board] already repeats a value in a row, column, or
  /// box, since such a board cannot be solved.
  static _Search? fromBoard(Board board) {
    final cells = List.of(board.cells);
    final rows = List.filled(Board.size, 0);
    final cols = List.filled(Board.size, 0);
    final boxes = List.filled(Board.size, 0);
    for (var i = 0; i < Board.cellCount; i++) {
      final value = cells[i];
      if (value == Board.emptyCell) continue;
      final (:row, :col) = Board.cellAt(i);
      final box = _boxOf(row, col);
      final bit = 1 << value;
      if (((rows[row] | cols[col] | boxes[box]) & bit) != 0) return null;
      rows[row] |= bit;
      cols[col] |= bit;
      boxes[box] |= bit;
    }
    return _Search._(cells, rows, cols, boxes);
  }

  static const int _allDigits = 0x3FE;

  final List<int> _cells;
  final List<int> _rows;
  final List<int> _cols;
  final List<int> _boxes;

  /// Fills empty cells depth-first, calling [onSolution] with each complete
  /// grid. Returns `true` as soon as [onSolution] asks to stop.
  bool run({
    required bool Function(List<int> cells) onSolution,
    Random? random,
  }) {
    // Branch on the empty cell with the fewest candidates to keep the search
    // tree small.
    var bestIndex = -1;
    var bestCandidates = 0;
    var bestCount = Board.size + 1;
    for (var i = 0; i < Board.cellCount; i++) {
      if (_cells[i] != Board.emptyCell) continue;
      final candidates = _candidatesAt(i);
      final count = _bitCount(candidates);
      if (count < bestCount) {
        bestIndex = i;
        bestCandidates = candidates;
        bestCount = count;
        if (count <= 1) break;
      }
    }

    if (bestIndex == -1) return onSolution(List.of(_cells));
    if (bestCount == 0) return false;

    final digits = [
      for (var digit = 1; digit <= Board.size; digit++)
        if ((bestCandidates & (1 << digit)) != 0) digit,
    ];
    if (random != null) digits.shuffle(random);

    final (:row, :col) = Board.cellAt(bestIndex);
    final box = _boxOf(row, col);
    for (final digit in digits) {
      final bit = 1 << digit;
      _cells[bestIndex] = digit;
      _rows[row] |= bit;
      _cols[col] |= bit;
      _boxes[box] |= bit;
      if (run(onSolution: onSolution, random: random)) return true;
      _cells[bestIndex] = Board.emptyCell;
      _rows[row] &= ~bit;
      _cols[col] &= ~bit;
      _boxes[box] &= ~bit;
    }
    return false;
  }

  int _candidatesAt(int index) {
    final (:row, :col) = Board.cellAt(index);
    return ~(_rows[row] | _cols[col] | _boxes[_boxOf(row, col)]) & _allDigits;
  }

  static int _boxOf(int row, int col) =>
      row ~/ Board.boxSize * Board.boxSize + col ~/ Board.boxSize;

  static int _bitCount(int mask) {
    var count = 0;
    for (var m = mask; m != 0; m &= m - 1) {
      count++;
    }
    return count;
  }
}
