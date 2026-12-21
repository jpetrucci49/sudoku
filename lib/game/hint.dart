import 'board.dart';
import 'validator.dart';

/// Picks the cell a hint should fill in from [solution].
///
/// Prefers [preferred] when it is empty or wrong. Otherwise fixes the first
/// wrong entry, or else picks the empty cell with the fewest possible values,
/// which is the most natural next move. Returns `null` once [board] matches
/// [solution].
Cell? findHint(Board board, Board solution, {Cell? preferred}) {
  bool needsHint(int row, int col) =>
      board.valueAt(row, col) != solution.valueAt(row, col);

  if (preferred != null && needsHint(preferred.row, preferred.col)) {
    return preferred;
  }

  Cell? best;
  var bestCandidates = Board.size + 1;
  for (var i = 0; i < Board.cellCount; i++) {
    final cell = Board.cellAt(i);
    if (!needsHint(cell.row, cell.col)) continue;
    if (board.cells[i] != Board.emptyCell) return cell;

    var candidates = 0;
    for (var value = 1; value <= Board.size; value++) {
      if (canPlace(board, cell.row, cell.col, value)) candidates++;
    }
    if (candidates < bestCandidates) {
      best = cell;
      bestCandidates = candidates;
    }
  }
  return best;
}
