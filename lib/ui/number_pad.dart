import 'package:flutter/material.dart';

import '../game/game.dart';

/// Buttons for entering 1-9 and erasing, for touch and mouse input.
class NumberPad extends StatelessWidget {
  const NumberPad({super.key, required this.onNumber, required this.onErase});

  final ValueChanged<int> onNumber;
  final VoidCallback onErase;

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
                    onPressed: () => onNumber(digit),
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
        const SizedBox(height: 12),
        OutlinedButton.icon(
          key: const ValueKey('pad-erase'),
          onPressed: onErase,
          icon: const Icon(Icons.backspace_outlined),
          label: const Text('Erase'),
        ),
      ],
    );
  }
}
