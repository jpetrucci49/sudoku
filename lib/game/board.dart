/// A cell position on the board, with zero-based [row] and [col].
typedef Cell = ({int row, int col});

/// An immutable 9x9 Sudoku grid stored in row-major order.
///
/// Each cell holds a digit from 1 to 9, or [emptyCell] when unfilled.
class Board {
  static const int size = 9;
  static const int boxSize = 3;
  static const int cellCount = size * size;
  static const int emptyCell = 0;

  Board(Iterable<int> cells) : _cells = List.unmodifiable(cells) {
    if (_cells.length != cellCount) {
      throw ArgumentError.value(
        _cells.length,
        'cells',
        'Expected $cellCount cells',
      );
    }
    for (final value in _cells) {
      RangeError.checkValueInInterval(value, emptyCell, size, 'cell value');
    }
  }

  Board.empty() : this(List.filled(cellCount, emptyCell));

  /// Parses 81 cells written as digits, with `0` or `.` for empty cells.
  ///
  /// Whitespace is ignored, so a board can be written one row per line.
  factory Board.parse(String source) {
    final chars = source.replaceAll(RegExp(r'\s'), '').split('');
    if (chars.length != cellCount) {
      throw FormatException(
        'Expected $cellCount cells, found ${chars.length}',
        source,
      );
    }
    return Board([
      for (final char in chars)
        if (char == '.')
          emptyCell
        else
          int.tryParse(char) ??
              (throw FormatException('Invalid cell "$char"', source)),
    ]);
  }

  final List<int> _cells;

  /// All cell values in row-major order. The list is unmodifiable.
  List<int> get cells => _cells;

  int valueAt(int row, int col) => _cells[indexOf(row, col)];

  bool isEmptyAt(int row, int col) => valueAt(row, col) == emptyCell;

  /// Returns a copy of this board with [value] placed at ([row], [col]).
  Board withValue(int row, int col, int value) {
    final cells = List.of(_cells);
    cells[indexOf(row, col)] = value;
    return Board(cells);
  }

  int get filledCount => _cells.where((value) => value != emptyCell).length;

  bool get isFull => filledCount == cellCount;

  static int indexOf(int row, int col) {
    RangeError.checkValueInInterval(row, 0, size - 1, 'row');
    RangeError.checkValueInInterval(col, 0, size - 1, 'col');
    return row * size + col;
  }

  static Cell cellAt(int index) => (row: index ~/ size, col: index % size);

  @override
  bool operator ==(Object other) {
    if (other is! Board) return false;
    for (var i = 0; i < cellCount; i++) {
      if (_cells[i] != other._cells[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_cells);

  @override
  String toString() =>
      _cells.map((value) => value == emptyCell ? '.' : '$value').join();
}
