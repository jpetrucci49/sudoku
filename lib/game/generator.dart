import 'dart:math';

import 'board.dart';
import 'puzzle.dart';
import 'solver.dart';

/// Generates a random puzzle with exactly one solution.
///
/// Starts from a random full grid and clears cells in random order until
/// [Difficulty.clues] remain, skipping any removal that would allow a second
/// solution. Hard puzzles can end with a few extra clues when no further cell
/// can be removed.
///
/// Pass a seeded [random] for reproducible puzzles.
Puzzle generatePuzzle(Difficulty difficulty, {Random? random}) {
  final rng = random ?? Random();
  final solution = solve(Board.empty(), random: rng)!;

  final cells = List.of(solution.cells);
  var clues = Board.cellCount;
  final removalOrder = List.generate(Board.cellCount, (i) => i)..shuffle(rng);
  for (final index in removalOrder) {
    if (clues <= difficulty.clues) break;
    final removed = cells[index];
    cells[index] = Board.emptyCell;
    if (countSolutions(Board(cells)) == 1) {
      clues--;
    } else {
      cells[index] = removed;
    }
  }

  return Puzzle(
    givens: Board(cells),
    solution: solution,
    difficulty: difficulty,
  );
}
