import 'board.dart';

/// Candidate digits the player has noted in each cell. Immutable; changes
/// return a new instance.
class PencilMarks {
  /// No notes in any cell.
  const PencilMarks.empty() : _masks = const [];

  const PencilMarks._(this._masks);

  /// Reads marks written by [toJson]. Throws a [FormatException] if the data
  /// is malformed.
  factory PencilMarks.fromJson(Object? json) {
    if (json is! List || json.length != Board.cellCount) {
      throw const FormatException('Expected a list of 81 pencil mark masks');
    }
    final masks = <int>[];
    for (final mask in json) {
      if (mask is! int || (mask & ~_allDigits) != 0) {
        throw FormatException('Invalid pencil mark mask: $mask');
      }
      masks.add(mask);
    }
    return PencilMarks._(List.unmodifiable(masks));
  }

  /// Bit `d` is set when digit `d` is noted, matching the solver's masks.
  static const int _allDigits = 0x3FE;

  /// One mask per cell in row-major order, or empty when there are no notes.
  final List<int> _masks;

  bool get isEmpty => _masks.every((mask) => mask == 0);

  bool has(int row, int col, int digit) =>
      (_maskAt(Board.indexOf(row, col)) & (1 << digit)) != 0;

  /// The noted digits in ([row], [col]), in ascending order.
  List<int> at(int row, int col) => [
    for (var digit = 1; digit <= Board.size; digit++)
      if (has(row, col, digit)) digit,
  ];

  /// Adds [digit] to the cell's notes, or removes it if already noted.
  PencilMarks toggled(int row, int col, int digit) {
    RangeError.checkValueInInterval(digit, 1, Board.size, 'digit');
    final masks = _mutableMasks();
    masks[Board.indexOf(row, col)] ^= 1 << digit;
    return PencilMarks._(List.unmodifiable(masks));
  }

  /// Clears every note in ([row], [col]).
  PencilMarks cleared(int row, int col) {
    final masks = _mutableMasks();
    masks[Board.indexOf(row, col)] = 0;
    return PencilMarks._(List.unmodifiable(masks));
  }

  /// Clears the cell's notes and removes [digit] from every cell in its row,
  /// column, and box. Used when [digit] is placed in ([row], [col]).
  PencilMarks placed(int row, int col, int digit) {
    final masks = _mutableMasks();
    final keep = ~(1 << digit);
    final boxRow = row - row % Board.boxSize;
    final boxCol = col - col % Board.boxSize;
    for (var i = 0; i < Board.size; i++) {
      masks[Board.indexOf(row, i)] &= keep;
      masks[Board.indexOf(i, col)] &= keep;
      masks[Board.indexOf(
            boxRow + i ~/ Board.boxSize,
            boxCol + i % Board.boxSize,
          )] &=
          keep;
    }
    masks[Board.indexOf(row, col)] = 0;
    return PencilMarks._(List.unmodifiable(masks));
  }

  List<int> toJson() => _mutableMasks();

  int _maskAt(int index) => _masks.isEmpty ? 0 : _masks[index];

  List<int> _mutableMasks() => [
    for (var i = 0; i < Board.cellCount; i++) _maskAt(i),
  ];

  @override
  bool operator ==(Object other) {
    if (other is! PencilMarks) return false;
    for (var i = 0; i < Board.cellCount; i++) {
      if (_maskAt(i) != other._maskAt(i)) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(toJson());
}
