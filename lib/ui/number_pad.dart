import 'package:flutter/material.dart';

import '../game/game.dart';

/// Buttons for entering 1-9, undo and redo, erasing, notes mode, and hints,
/// for touch and mouse input.
class NumberPad extends StatelessWidget {
  const NumberPad({
    super.key,
    this.enabled = true,
    required this.notesMode,
    required this.onNumber,
    this.onUndo,
    this.onRedo,
    required this.onToggleNotes,
    required this.onErase,
    required this.onHint,
  });

  /// When false, every button is shown disabled.
  final bool enabled;
  final bool notesMode;
  final ValueChanged<int> onNumber;

  /// Null when there is nothing to undo, which disables the button.
  final VoidCallback? onUndo;

  /// Null when there is nothing to redo, which disables the button.
  final VoidCallback? onRedo;
  final VoidCallback onToggleNotes;
  final VoidCallback onErase;
  final VoidCallback onHint;

  @override
  Widget build(BuildContext context) {
    final textStyle = Theme.of(context).textTheme.titleLarge;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (var digit = 1; digit <= Board.size; digit++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: FilledButton.tonal(
                    key: ValueKey('pad-$digit'),
                    onPressed: enabled ? () => onNumber(digit) : null,
                    style: FilledButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text('$digit', style: textStyle),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _ActionButton(
                key: const ValueKey('pad-undo'),
                icon: Icons.undo,
                label: 'Undo',
                onPressed: enabled ? onUndo : null,
              ),
            ),
            Expanded(
              child: _ActionButton(
                key: const ValueKey('pad-redo'),
                icon: Icons.redo,
                label: 'Redo',
                onPressed: enabled ? onRedo : null,
              ),
            ),
            Expanded(
              child: _ActionButton(
                key: const ValueKey('pad-erase'),
                icon: Icons.backspace_outlined,
                label: 'Erase',
                onPressed: enabled ? onErase : null,
              ),
            ),
            Expanded(
              child: _ActionButton(
                key: const ValueKey('pad-notes'),
                icon: notesMode ? Icons.edit : Icons.edit_outlined,
                label: 'Notes',
                selected: notesMode,
                onPressed: enabled ? onToggleNotes : null,
              ),
            ),
            Expanded(
              child: _ActionButton(
                key: const ValueKey('pad-hint'),
                icon: Icons.lightbulb_outline,
                label: 'Hint',
                onPressed: enabled ? onHint : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// A compact button with its icon above the label, so several fit in a row
/// on narrow screens.
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Semantics(
        toggled: selected ? true : null,
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            backgroundColor: selected ? scheme.secondaryContainer : null,
            foregroundColor: selected
                ? scheme.onSecondaryContainer
                : scheme.onSurfaceVariant,
            padding: const EdgeInsets.symmetric(vertical: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
