import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/game/game.dart';

import 'fixtures.dart';

void main() {
  final saved = SavedGame(
    puzzle: Puzzle(
      givens: puzzle,
      solution: solution,
      difficulty: Difficulty.medium,
    ),
    board: puzzle.withValue(0, 2, 4),
    elapsed: const Duration(minutes: 3, seconds: 7),
    hintsUsed: 2,
    pencilMarks: const PencilMarks.empty().toggled(0, 3, 2).toggled(0, 3, 6),
  );

  Map<String, Object?> json() => saved.toJson();

  test('round-trips through JSON', () {
    final restored = SavedGame.fromJson(json());

    expect(restored.puzzle.givens, puzzle);
    expect(restored.puzzle.solution, solution);
    expect(restored.puzzle.difficulty, Difficulty.medium);
    expect(restored.board, saved.board);
    expect(restored.elapsed, saved.elapsed);
    expect(restored.hintsUsed, 2);
    expect(restored.pencilMarks, saved.pencilMarks);
  });

  test('treats missing pencil marks as none', () {
    final restored = SavedGame.fromJson(json()..remove('pencilMarks'));

    expect(restored.pencilMarks.isEmpty, isTrue);
  });

  test('rejects malformed pencil marks', () {
    expect(
      () => SavedGame.fromJson({...json(), 'pencilMarks': 'oops'}),
      throwsFormatException,
    );
  });

  test('treats a missing hint count as zero', () {
    final restored = SavedGame.fromJson(json()..remove('hintsUsed'));

    expect(restored.hintsUsed, 0);
  });

  test('rejects an invalid hint count', () {
    expect(
      () => SavedGame.fromJson({...json(), 'hintsUsed': -1}),
      throwsFormatException,
    );
    expect(
      () => SavedGame.fromJson({...json(), 'hintsUsed': '2'}),
      throwsFormatException,
    );
  });

  test('rejects an unsupported version', () {
    expect(
      () => SavedGame.fromJson({...json(), 'version': 2}),
      throwsFormatException,
    );
  });

  test('rejects missing or mistyped fields', () {
    expect(
      () => SavedGame.fromJson(json()..remove('board')),
      throwsFormatException,
    );
    expect(
      () => SavedGame.fromJson({...json(), 'elapsedSeconds': '187'}),
      throwsFormatException,
    );
  });

  test('rejects negative elapsed time', () {
    expect(
      () => SavedGame.fromJson({...json(), 'elapsedSeconds': -1}),
      throwsFormatException,
    );
  });

  test('rejects an unknown difficulty', () {
    expect(
      () => SavedGame.fromJson({...json(), 'difficulty': 'expert'}),
      throwsFormatException,
    );
  });

  test('rejects a malformed board', () {
    expect(
      () => SavedGame.fromJson({...json(), 'board': '123'}),
      throwsFormatException,
    );
  });

  test('rejects a board that changes a given', () {
    expect(
      () => SavedGame.fromJson({
        ...json(),
        'board': puzzle.withValue(0, 0, 1).toString(),
      }),
      throwsFormatException,
    );
  });
}
