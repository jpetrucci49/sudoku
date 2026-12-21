import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/game/game.dart';

void main() {
  for (final difficulty in Difficulty.values) {
    group('generatePuzzle(${difficulty.name})', () {
      late final Puzzle generated;

      setUpAll(() {
        generated = generatePuzzle(difficulty, random: Random(42));
      });

      test('has exactly one solution', () {
        expect(countSolutions(generated.givens), 1);
      });

      test('has a valid solution that matches every given', () {
        expect(isSolved(generated.solution), isTrue);
        for (var i = 0; i < Board.cellCount; i++) {
          final given = generated.givens.cells[i];
          if (given != Board.emptyCell) {
            expect(given, generated.solution.cells[i]);
          }
        }
      });

      test('has no fewer clues than the difficulty targets', () {
        expect(
          generated.givens.filledCount,
          greaterThanOrEqualTo(difficulty.clues),
        );
        expect(generated.difficulty, difficulty);
      });
    });
  }

  test('easy and medium puzzles hit their clue targets exactly', () {
    for (final difficulty in [Difficulty.easy, Difficulty.medium]) {
      final generated = generatePuzzle(difficulty, random: Random(7));
      expect(generated.givens.filledCount, difficulty.clues);
    }
  });

  test('the same seed produces the same puzzle', () {
    final first = generatePuzzle(Difficulty.medium, random: Random(3));
    final second = generatePuzzle(Difficulty.medium, random: Random(3));

    expect(first.givens, second.givens);
    expect(first.solution, second.solution);
  });
}
