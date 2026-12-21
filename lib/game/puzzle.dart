import 'board.dart';

enum Difficulty {
  easy(clues: 40),
  medium(clues: 32),
  hard(clues: 26);

  const Difficulty({required this.clues});

  /// Target number of given cells. Fewer clues make a puzzle harder.
  final int clues;
}

/// A puzzle's starting cells and its unique solution.
class Puzzle {
  const Puzzle({
    required this.givens,
    required this.solution,
    required this.difficulty,
  });

  final Board givens;
  final Board solution;
  final Difficulty difficulty;
}
