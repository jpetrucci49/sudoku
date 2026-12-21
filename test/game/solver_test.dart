import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/game/game.dart';

import 'fixtures.dart';

void main() {
  group('solve', () {
    test('solves a puzzle', () {
      expect(solve(puzzle), solution);
    });

    test('returns a solved board unchanged', () {
      expect(solve(solution), solution);
    });

    test('returns null when the board already has a conflict', () {
      expect(solve(puzzle.withValue(0, 8, 5)), isNull);
    });

    test('returns null when the board has no solution', () {
      // The last cell of row 0 can only be 9, but column 8 already has a 9.
      final board = Board.parse('12345678.........9${'.' * 63}');

      expect(findConflicts(board), isEmpty);
      expect(solve(board), isNull);
    });

    test('fills an empty board with a valid random solution', () {
      final first = solve(Board.empty(), random: Random(1))!;
      final second = solve(Board.empty(), random: Random(2))!;

      expect(isSolved(first), isTrue);
      expect(isSolved(second), isTrue);
      expect(first, isNot(second));
    });
  });

  group('countSolutions', () {
    test('is 1 for a puzzle with a unique solution', () {
      expect(countSolutions(puzzle), 1);
    });

    test('stops at the limit for a board with many solutions', () {
      expect(countSolutions(Board.empty()), 2);
      expect(countSolutions(Board.empty(), limit: 5), 5);
    });

    test('is 0 for an unsolvable board', () {
      expect(countSolutions(puzzle.withValue(0, 8, 5)), 0);
    });
  });
}
