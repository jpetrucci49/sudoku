import 'package:flutter/material.dart';

import '../game/game.dart';
import 'game_controller.dart';

/// The 9x9 grid. Highlights the selected cell, its row, column, and box,
/// matching values, and conflicts.
class SudokuBoard extends StatelessWidget {
  const SudokuBoard({
    super.key,
    required this.controller,
    required this.onCellTap,
  });

  final GameController controller;
  final void Function(int row, int col) onCellTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final board = controller.board;
    final selected = controller.selected;
    final selectedValue = selected == null
        ? Board.emptyCell
        : board.valueAt(selected.row, selected.col);

    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: scheme.onSurface, width: 2),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final fontSize = constraints.maxWidth / Board.size * 0.55;
            return Column(
              children: [
                for (var row = 0; row < Board.size; row++)
                  Expanded(
                    child: Row(
                      children: [
                        for (var col = 0; col < Board.size; col++)
                          Expanded(
                            child: _CellView(
                              key: ValueKey('cell-$row-$col'),
                              row: row,
                              col: col,
                              value: board.valueAt(row, col),
                              pencilMarks: controller.pencilMarks.at(row, col),
                              highlightedDigit: selectedValue,
                              isGiven: controller.isGiven(row, col),
                              isSelected:
                                  selected?.row == row && selected?.col == col,
                              isRelated:
                                  selected != null &&
                                  _sharesUnit(selected, row, col),
                              isSameValue:
                                  selectedValue != Board.emptyCell &&
                                  board.valueAt(row, col) == selectedValue,
                              isConflict: controller.conflicts.contains((
                                row: row,
                                col: col,
                              )),
                              fontSize: fontSize,
                              onTap: () => onCellTap(row, col),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  static bool _sharesUnit(Cell cell, int row, int col) =>
      cell.row == row ||
      cell.col == col ||
      (cell.row ~/ Board.boxSize == row ~/ Board.boxSize &&
          cell.col ~/ Board.boxSize == col ~/ Board.boxSize);
}

class _CellView extends StatelessWidget {
  const _CellView({
    super.key,
    required this.row,
    required this.col,
    required this.value,
    required this.pencilMarks,
    required this.highlightedDigit,
    required this.isGiven,
    required this.isSelected,
    required this.isRelated,
    required this.isSameValue,
    required this.isConflict,
    required this.fontSize,
    required this.onTap,
  });

  final int row;
  final int col;
  final int value;

  /// Noted digits, shown only while the cell is empty.
  final List<int> pencilMarks;

  /// The selected cell's value, emphasized among the pencil marks.
  final int highlightedDigit;

  final bool isGiven;
  final bool isSelected;
  final bool isRelated;
  final bool isSameValue;
  final bool isConflict;
  final double fontSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final background = isSelected
        ? scheme.primaryContainer
        : isConflict
        ? scheme.errorContainer
        : isSameValue
        ? scheme.secondaryContainer
        : isRelated
        ? scheme.surfaceContainerHighest
        : scheme.surface;

    final textColor = isConflict
        ? scheme.error
        : isGiven
        ? scheme.onSurface
        : scheme.primary;

    BorderSide divider(int index) => index == Board.size - 1
        ? BorderSide.none
        : (index + 1) % Board.boxSize == 0
        ? BorderSide(color: scheme.onSurface, width: 2)
        : BorderSide(color: scheme.outlineVariant);

    final isEmpty = value == Board.emptyCell;
    final contents = isEmpty
        ? pencilMarks.isEmpty
              ? 'empty'
              : 'notes ${pencilMarks.join(', ')}'
        : '$value';

    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Row ${row + 1}, column ${col + 1}, $contents',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: background,
            border: Border(right: divider(col), bottom: divider(row)),
          ),
          alignment: Alignment.center,
          child: isEmpty
              ? _PencilMarksView(
                  digits: pencilMarks,
                  highlightedDigit: highlightedDigit,
                  fontSize: fontSize * 0.5,
                )
              : Text(
                  '$value',
                  style: TextStyle(
                    fontSize: fontSize,
                    color: textColor,
                    fontWeight: isGiven ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
        ),
      ),
    );
  }
}

/// Noted digits laid out in a 3x3 grid, each in the position of its number
/// on a phone keypad (1 top-left, 9 bottom-right).
class _PencilMarksView extends StatelessWidget {
  const _PencilMarksView({
    required this.digits,
    required this.highlightedDigit,
    required this.fontSize,
  });

  final List<int> digits;
  final int highlightedDigit;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    if (digits.isEmpty) return const SizedBox.expand();
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(1),
      child: Column(
        children: [
          for (var r = 0; r < Board.boxSize; r++)
            Expanded(
              child: Row(
                children: [
                  for (var c = 0; c < Board.boxSize; c++)
                    Expanded(
                      child: Center(
                        child: _mark(scheme, r * Board.boxSize + c + 1),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget? _mark(ColorScheme scheme, int digit) {
    if (!digits.contains(digit)) return null;
    final highlighted = digit == highlightedDigit;
    return Text(
      '$digit',
      style: TextStyle(
        fontSize: fontSize,
        height: 1,
        color: highlighted ? scheme.primary : scheme.onSurfaceVariant,
        fontWeight: highlighted ? FontWeight.w700 : FontWeight.w400,
      ),
    );
  }
}
