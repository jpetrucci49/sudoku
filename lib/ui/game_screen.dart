import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/game.dart';
import 'game_controller.dart';
import 'number_pad.dart';
import 'sudoku_board.dart';

const _digitRowKeys = [
  LogicalKeyboardKey.digit1,
  LogicalKeyboardKey.digit2,
  LogicalKeyboardKey.digit3,
  LogicalKeyboardKey.digit4,
  LogicalKeyboardKey.digit5,
  LogicalKeyboardKey.digit6,
  LogicalKeyboardKey.digit7,
  LogicalKeyboardKey.digit8,
  LogicalKeyboardKey.digit9,
];

const _numpadKeys = [
  LogicalKeyboardKey.numpad1,
  LogicalKeyboardKey.numpad2,
  LogicalKeyboardKey.numpad3,
  LogicalKeyboardKey.numpad4,
  LogicalKeyboardKey.numpad5,
  LogicalKeyboardKey.numpad6,
  LogicalKeyboardKey.numpad7,
  LogicalKeyboardKey.numpad8,
  LogicalKeyboardKey.numpad9,
];

final _eraseKeys = {
  LogicalKeyboardKey.backspace,
  LogicalKeyboardKey.delete,
  LogicalKeyboardKey.digit0,
  LogicalKeyboardKey.numpad0,
};

String _difficultyLabel(Difficulty difficulty) => switch (difficulty) {
  Difficulty.easy => 'Easy',
  Difficulty.medium => 'Medium',
  Difficulty.hard => 'Hard',
};

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.controller});

  /// Uses this controller instead of starting a new easy game. The caller
  /// keeps ownership and must dispose it.
  final GameController? controller;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final GameController _controller = widget.controller ?? GameController();
  final _focusNode = FocusNode(debugLabel: 'game');

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;

    final digitIndex = max(
      _digitRowKeys.indexOf(key),
      _numpadKeys.indexOf(key),
    );
    if (digitIndex != -1) {
      _controller.enter(digitIndex + 1);
    } else if (_eraseKeys.contains(key)) {
      _controller.erase();
    } else if (key == LogicalKeyboardKey.arrowUp) {
      _controller.moveSelection(-1, 0);
    } else if (key == LogicalKeyboardKey.arrowDown) {
      _controller.moveSelection(1, 0);
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      _controller.moveSelection(0, -1);
    } else if (key == LogicalKeyboardKey.arrowRight) {
      _controller.moveSelection(0, 1);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  Future<void> _newGame(Difficulty difficulty) async {
    if (_controller.hasProgress && !_controller.isWon) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Start a new game?'),
          content: const Text('Your progress on this puzzle will be lost.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('New game'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    _controller.newGame(difficulty);
    _focusNode.requestFocus();
  }

  void _selectCell(int row, int col) {
    _controller.select(row, col);
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sudoku'),
        actions: [
          PopupMenuButton<Difficulty>(
            tooltip: 'New game',
            icon: const Icon(Icons.add),
            onSelected: _newGame,
            itemBuilder: (context) => [
              for (final difficulty in Difficulty.values)
                PopupMenuItem(
                  value: difficulty,
                  child: Text(_difficultyLabel(difficulty)),
                ),
            ],
          ),
        ],
      ),
      body: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _handleKey,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Leave room below the board for the label and number pad.
              final boardSize = min(
                constraints.maxWidth - 32,
                constraints.maxHeight - 200,
              ).clamp(260.0, 520.0);
              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: boardSize,
                    child: ListenableBuilder(
                      listenable: _controller,
                      builder: (context, _) => Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _difficultyLabel(_controller.puzzle.difficulty),
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          SudokuBoard(
                            controller: _controller,
                            onCellTap: _selectCell,
                          ),
                          const SizedBox(height: 16),
                          if (_controller.isWon)
                            _SolvedMessage(
                              onPlayAgain: () =>
                                  _newGame(_controller.puzzle.difficulty),
                            )
                          else
                            NumberPad(
                              onNumber: _controller.enter,
                              onErase: _controller.erase,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SolvedMessage extends StatelessWidget {
  const _SolvedMessage({required this.onPlayAgain});

  final VoidCallback onPlayAgain;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'You solved it!',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: onPlayAgain, child: const Text('Play again')),
      ],
    );
  }
}
