import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/game/game.dart';

import 'fixtures.dart';

int _candidateCount(Board board, Cell cell) => [
  for (var value = 1; value <= Board.size; value++)
    if (canPlace(board, cell.row, cell.col, value)) value,
].length;

void main() {
  test('returns null when the board matches the solution', () {
    expect(findHint(solution, solution), isNull);
  });

  test('uses the preferred cell when it is empty', () {
    expect(findHint(puzzle, solution, preferred: (row: 0, col: 2)), (
      row: 0,
      col: 2,
    ));
  });

  test('uses the preferred cell when its entry is wrong', () {
    final board = puzzle.withValue(0, 2, 1);

    expect(findHint(board, solution, preferred: (row: 0, col: 2)), (
      row: 0,
      col: 2,
    ));
  });

  test('skips a preferred cell that is a given or already correct', () {
    final board = puzzle.withValue(0, 2, 4);

    final fromGiven = findHint(board, solution, preferred: (row: 0, col: 0));
    final fromCorrect = findHint(board, solution, preferred: (row: 0, col: 2));

    expect(fromGiven, isNotNull);
    expect(fromGiven, isNot((row: 0, col: 0)));
    expect(fromCorrect, isNotNull);
    expect(fromCorrect, isNot((row: 0, col: 2)));
  });

  test('fixes a wrong entry before filling empty cells', () {
    final board = puzzle.withValue(8, 0, 1);

    expect(findHint(board, solution), (row: 8, col: 0));
  });

  test('otherwise picks an empty cell with the fewest candidates', () {
    final hint = findHint(puzzle, solution)!;

    final fewest = [
      for (var i = 0; i < Board.cellCount; i++)
        if (puzzle.cells[i] == Board.emptyCell)
          _candidateCount(puzzle, Board.cellAt(i)),
    ].reduce((a, b) => a < b ? a : b);

    expect(puzzle.isEmptyAt(hint.row, hint.col), isTrue);
    expect(_candidateCount(puzzle, hint), fewest);
  });
}
