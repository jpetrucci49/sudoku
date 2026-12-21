import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/game/game.dart';

import 'fixtures.dart';

void main() {
  group('Board.parse', () {
    test('reads digits, dots, and zeros, ignoring whitespace', () {
      final board = Board.parse('1.3\n0${'.' * 77}');

      expect(board.valueAt(0, 0), 1);
      expect(board.valueAt(0, 1), Board.emptyCell);
      expect(board.valueAt(0, 2), 3);
      expect(board.valueAt(0, 3), Board.emptyCell);
      expect(board.filledCount, 2);
    });

    test('round-trips through toString', () {
      expect(Board.parse(puzzle.toString()), puzzle);
    });

    test('rejects the wrong number of cells', () {
      expect(() => Board.parse('123'), throwsFormatException);
    });

    test('rejects characters other than digits and dots', () {
      expect(() => Board.parse('x' * Board.cellCount), throwsFormatException);
    });
  });

  test('constructor rejects values outside 0-9', () {
    final cells = List.filled(Board.cellCount, 0)..[0] = 10;
    expect(() => Board(cells), throwsRangeError);
  });

  test('withValue returns a new board and leaves the original unchanged', () {
    final updated = puzzle.withValue(0, 2, 4);

    expect(updated.valueAt(0, 2), 4);
    expect(puzzle.isEmptyAt(0, 2), isTrue);
  });

  test('valueAt rejects positions off the board', () {
    expect(() => puzzle.valueAt(9, 0), throwsRangeError);
    expect(() => puzzle.valueAt(0, -1), throwsRangeError);
  });

  test('isFull is true only when every cell has a value', () {
    expect(Board.empty().isFull, isFalse);
    expect(puzzle.isFull, isFalse);
    expect(solution.isFull, isTrue);
  });

  test('boards with the same cells are equal', () {
    expect(Board.parse(solution.toString()), solution);
    expect(Board.parse(solution.toString()).hashCode, solution.hashCode);
    expect(puzzle, isNot(solution));
  });
}
