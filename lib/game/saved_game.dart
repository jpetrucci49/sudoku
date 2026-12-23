import 'board.dart';
import 'pencil_marks.dart';
import 'puzzle.dart';

/// A game in progress, in a form that can be stored and restored later.
class SavedGame {
  const SavedGame({
    required this.puzzle,
    required this.board,
    required this.elapsed,
    this.hintsUsed = 0,
    this.mistakes = 0,
    this.pencilMarks = const PencilMarks.empty(),
  });

  /// Reads a game written by [toJson]. Throws a [FormatException] if the data
  /// is malformed or the board no longer matches the puzzle's givens.
  factory SavedGame.fromJson(Map<String, Object?> json) {
    if (json
        case {
          'version': _version,
          'difficulty': final String difficultyName,
          'givens': final String givensSource,
          'solution': final String solutionSource,
          'board': final String boardSource,
          'elapsedSeconds': final int elapsedSeconds,
        }
        when elapsedSeconds >= 0) {
      // Saves from before these counts existed don't have them.
      final hintsUsed = _optionalCount(json, 'hintsUsed');
      final mistakes = _optionalCount(json, 'mistakes');
      final difficulty = Difficulty.values.asNameMap()[difficultyName];
      if (difficulty == null) {
        throw FormatException('Unknown difficulty "$difficultyName"');
      }
      final givens = Board.parse(givensSource);
      final board = Board.parse(boardSource);
      for (var i = 0; i < Board.cellCount; i++) {
        final given = givens.cells[i];
        if (given != Board.emptyCell && board.cells[i] != given) {
          throw const FormatException('Board does not match the givens');
        }
      }
      return SavedGame(
        puzzle: Puzzle(
          givens: givens,
          solution: Board.parse(solutionSource),
          difficulty: difficulty,
        ),
        board: board,
        elapsed: Duration(seconds: elapsedSeconds),
        hintsUsed: hintsUsed,
        mistakes: mistakes,
        pencilMarks: json.containsKey('pencilMarks')
            ? PencilMarks.fromJson(json['pencilMarks'])
            : const PencilMarks.empty(),
      );
    }
    throw const FormatException('Invalid saved game');
  }

  static int _optionalCount(Map<String, Object?> json, String key) {
    final count = json[key] ?? 0;
    if (count is! int || count < 0) {
      throw FormatException('Invalid $key');
    }
    return count;
  }

  static const _version = 1;

  final Puzzle puzzle;

  /// The givens plus the player's entries.
  final Board board;

  final Duration elapsed;

  final int hintsUsed;

  /// Values entered that didn't match the solution.
  final int mistakes;

  final PencilMarks pencilMarks;

  /// Whether the player has entered any values or notes.
  bool get hasProgress => board != puzzle.givens || !pencilMarks.isEmpty;

  Map<String, Object?> toJson() => {
    'version': _version,
    'difficulty': puzzle.difficulty.name,
    'givens': puzzle.givens.toString(),
    'solution': puzzle.solution.toString(),
    'board': board.toString(),
    'elapsedSeconds': elapsed.inSeconds,
    'hintsUsed': hintsUsed,
    'mistakes': mistakes,
    'pencilMarks': pencilMarks.toJson(),
  };
}
