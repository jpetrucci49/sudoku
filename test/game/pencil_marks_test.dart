import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/game/game.dart';

void main() {
  const empty = PencilMarks.empty();

  test('starts with no marks', () {
    expect(empty.isEmpty, isTrue);
    expect(empty.at(4, 4), isEmpty);
    expect(empty.has(4, 4, 5), isFalse);
  });

  test('toggled adds a mark, then removes it', () {
    final marked = empty.toggled(0, 0, 3);
    expect(marked.has(0, 0, 3), isTrue);
    expect(marked.isEmpty, isFalse);
    expect(empty.has(0, 0, 3), isFalse);

    expect(marked.toggled(0, 0, 3), empty);
  });

  test('toggled rejects digits outside 1-9', () {
    expect(() => empty.toggled(0, 0, 0), throwsRangeError);
    expect(() => empty.toggled(0, 0, 10), throwsRangeError);
  });

  test('at lists marks in ascending order', () {
    final marks = empty.toggled(2, 5, 9).toggled(2, 5, 1).toggled(2, 5, 4);

    expect(marks.at(2, 5), [1, 4, 9]);
  });

  test('cleared removes every mark in one cell only', () {
    final marks = empty.toggled(0, 0, 1).toggled(0, 0, 2).toggled(1, 1, 1);

    final cleared = marks.cleared(0, 0);

    expect(cleared.at(0, 0), isEmpty);
    expect(cleared.at(1, 1), [1]);
  });

  test('placed removes the digit from the row, column, and box', () {
    final marks = empty
        .toggled(4, 4, 7) // the placed cell
        .toggled(4, 0, 7) // same row
        .toggled(8, 4, 7) // same column
        .toggled(3, 5, 7) // same box
        .toggled(0, 0, 7) // unrelated cell
        .toggled(4, 0, 2); // other digit in a peer

    final placed = marks.placed(4, 4, 7);

    expect(placed.at(4, 4), isEmpty);
    expect(placed.has(4, 0, 7), isFalse);
    expect(placed.has(8, 4, 7), isFalse);
    expect(placed.has(3, 5, 7), isFalse);
    expect(placed.has(0, 0, 7), isTrue);
    expect(placed.has(4, 0, 2), isTrue);
  });

  test('placed clears other digits in the placed cell', () {
    final marks = empty.toggled(4, 4, 1).toggled(4, 4, 2);

    expect(marks.placed(4, 4, 3).at(4, 4), isEmpty);
  });

  test('round-trips through JSON', () {
    final marks = empty.toggled(0, 0, 1).toggled(8, 8, 9);

    expect(PencilMarks.fromJson(marks.toJson()), marks);
  });

  test('an all-zero list equals no marks', () {
    expect(PencilMarks.fromJson(List.filled(Board.cellCount, 0)), empty);
  });

  test('fromJson rejects malformed data', () {
    expect(() => PencilMarks.fromJson(null), throwsFormatException);
    expect(() => PencilMarks.fromJson([1, 2]), throwsFormatException);
    expect(
      () => PencilMarks.fromJson(List.filled(Board.cellCount, 'x')),
      throwsFormatException,
    );
    // Bit 0 doesn't correspond to a digit.
    expect(
      () => PencilMarks.fromJson(List.filled(Board.cellCount, 1)),
      throwsFormatException,
    );
    expect(
      () => PencilMarks.fromJson(List.filled(Board.cellCount, 1 << 10)),
      throwsFormatException,
    );
  });
}
