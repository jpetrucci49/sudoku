import 'board.dart';

/// Every row, column, and 3x3 box on the board.
final List<List<Cell>> _units = [
  for (var row = 0; row < Board.size; row++)
    [for (var col = 0; col < Board.size; col++) (row: row, col: col)],
  for (var col = 0; col < Board.size; col++)
    [for (var row = 0; row < Board.size; row++) (row: row, col: col)],
  for (var box = 0; box < Board.size; box++)
    [
      for (var i = 0; i < Board.size; i++)
        (
          row: box ~/ Board.boxSize * Board.boxSize + i ~/ Board.boxSize,
          col: box % Board.boxSize * Board.boxSize + i % Board.boxSize,
        ),
    ],
];

/// Returns every filled cell whose value repeats in its row, column, or box.
Set<Cell> findConflicts(Board board) {
  final conflicts = <Cell>{};
  for (final unit in _units) {
    final cellsByValue = <int, List<Cell>>{};
    for (final cell in unit) {
      final value = board.valueAt(cell.row, cell.col);
      if (value != Board.emptyCell) {
        (cellsByValue[value] ??= []).add(cell);
      }
    }
    for (final cells in cellsByValue.values) {
      if (cells.length > 1) conflicts.addAll(cells);
    }
  }
  return conflicts;
}

/// Whether [value] can go at ([row], [col]) without repeating in that cell's
/// row, column, or box. The cell's own current value is ignored.
bool canPlace(Board board, int row, int col, int value) {
  final boxRow = row - row % Board.boxSize;
  final boxCol = col - col % Board.boxSize;
  for (var i = 0; i < Board.size; i++) {
    if (i != col && board.valueAt(row, i) == value) return false;
    if (i != row && board.valueAt(i, col) == value) return false;
    final r = boxRow + i ~/ Board.boxSize;
    final c = boxCol + i % Board.boxSize;
    if ((r != row || c != col) && board.valueAt(r, c) == value) return false;
  }
  return true;
}

/// Whether every cell is filled and no row, column, or box repeats a value.
bool isSolved(Board board) => board.isFull && findConflicts(board).isEmpty;
