import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/game/game.dart';

import 'fixtures.dart';

void main() {
  group('findConflicts', () {
    test('finds none on a valid board', () {
      expect(findConflicts(puzzle), isEmpty);
      expect(findConflicts(solution), isEmpty);
    });

    test('flags both cells when a row repeats a value', () {
      final board = puzzle.withValue(0, 6, 3);

      expect(findConflicts(board), {(row: 0, col: 1), (row: 0, col: 6)});
    });

    test('flags both cells when a column repeats a value', () {
      final board = puzzle.withValue(8, 0, 5);

      expect(findConflicts(board), {(row: 0, col: 0), (row: 8, col: 0)});
    });

    test('flags both cells when a box repeats a value', () {
      final board = puzzle.withValue(2, 2, 5);

      expect(findConflicts(board), {(row: 0, col: 0), (row: 2, col: 2)});
    });
  });

  group('canPlace', () {
    test('allows a value that is not in the row, column, or box', () {
      expect(canPlace(puzzle, 0, 3, 6), isTrue);
    });

    test('rejects a value already in the row', () {
      expect(canPlace(puzzle, 0, 3, 3), isFalse);
    });

    test('rejects a value already in the column', () {
      expect(canPlace(puzzle, 0, 3, 4), isFalse);
    });

    test('rejects a value already in the box', () {
      expect(canPlace(puzzle, 0, 3, 9), isFalse);
    });

    test("ignores the cell's own current value", () {
      expect(canPlace(puzzle, 0, 0, 5), isTrue);
    });
  });

  group('isSolved', () {
    test('is true for a complete, valid board', () {
      expect(isSolved(solution), isTrue);
    });

    test('is false for an incomplete board', () {
      expect(isSolved(puzzle), isFalse);
    });

    test('is false for a full board with conflicts', () {
      final swapped = solution
          .withValue(0, 0, solution.valueAt(0, 1))
          .withValue(0, 1, solution.valueAt(0, 0));

      expect(swapped.isFull, isTrue);
      expect(isSolved(swapped), isFalse);
    });
  });
}
