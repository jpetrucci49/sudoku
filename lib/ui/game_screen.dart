import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/game.dart';
import '../storage/game_store.dart';
import '../sync/sync_controller.dart';
import 'format.dart';
import 'game_controller.dart';
import 'number_pad.dart';
import 'settings.dart';
import 'sudoku_board.dart';
import 'sync.dart';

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
  const GameScreen({super.key, this.controller, this.store});

  /// Uses this controller instead of creating one. The caller keeps ownership
  /// and must dispose it.
  final GameController? controller;

  /// Where to resume the last game from and save progress to. Ignored when
  /// [controller] is given.
  final GameStore? store;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final GameController _controller =
      widget.controller ?? _createController(widget.store);
  final _focusNode = FocusNode(debugLabel: 'game');
  late final AppLifecycleListener _lifecycleListener;
  SyncController? _sync;
  StreamSubscription<SavedGame?>? _remoteGames;

  static GameController _createController(GameStore? store) {
    final saved = store?.load();
    return saved == null
        ? GameController(store: store)
        : GameController.fromSavedGame(saved, store: store);
  }

  @override
  void initState() {
    super.initState();
    _controller.startTimer();
    _lifecycleListener = AppLifecycleListener(
      onStateChange: (state) {
        if (state == AppLifecycleState.resumed) {
          _controller.startTimer();
        } else {
          _controller.pauseTimer();
        }
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final sync = SyncScope.maybeOf(context, listen: false);
    if (sync != _sync) {
      unawaited(_remoteGames?.cancel());
      _sync = sync;
      _remoteGames = sync?.remoteGames.listen(_onRemoteGame);
    }
  }

  /// Switches to the game synced from another device, or starts a new one if
  /// it was finished there.
  void _onRemoteGame(SavedGame? game) {
    if (game == null) {
      _controller.newGame(_controller.puzzle.difficulty);
      return;
    }
    _controller.loadSavedGame(game);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text('Picked up your game from another device.')),
    );
  }

  @override
  void dispose() {
    unawaited(_remoteGames?.cancel());
    _lifecycleListener.dispose();
    _controller.pauseTimer();
    if (widget.controller == null) _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;

    // Cmd on Apple platforms, Ctrl elsewhere; accept either everywhere.
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isMetaPressed || keyboard.isControlPressed) {
      if (key == LogicalKeyboardKey.keyZ) {
        keyboard.isShiftPressed ? _controller.redo() : _controller.undo();
      } else if (key == LogicalKeyboardKey.keyY) {
        _controller.redo();
      } else {
        // Leave other shortcuts, like Cmd+H, to the system.
        return KeyEventResult.ignored;
      }
      return KeyEventResult.handled;
    }

    final digitIndex = max(
      _digitRowKeys.indexOf(key),
      _numpadKeys.indexOf(key),
    );
    if (digitIndex != -1) {
      _controller.enter(digitIndex + 1);
    } else if (_eraseKeys.contains(key)) {
      _controller.erase();
    } else if (key == LogicalKeyboardKey.keyH) {
      _controller.hint();
    } else if (key == LogicalKeyboardKey.keyN) {
      _controller.toggleNotesMode();
    } else if (key == LogicalKeyboardKey.keyP) {
      _controller.togglePause();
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
          const SyncButton(),
          const ThemeMenuButton(),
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
              // Leave room for the label above the board and the number pad
              // and actions below it.
              final boardSize = min(
                constraints.maxWidth - 32,
                constraints.maxHeight - 220,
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
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _difficultyLabel(
                                        _controller.puzzle.difficulty,
                                      ),
                                      style: textTheme.titleMedium,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      'Mistakes: ${_controller.mistakes}',
                                      key: const ValueKey('mistakes'),
                                      style: textTheme.bodySmall,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _ElapsedTime(elapsed: _controller.elapsed),
                                  if (!_controller.isWon)
                                    IconButton(
                                      key: const ValueKey('pause-button'),
                                      tooltip: _controller.isPaused
                                          ? 'Resume'
                                          : 'Pause',
                                      visualDensity: VisualDensity.compact,
                                      onPressed: _controller.togglePause,
                                      icon: Icon(
                                        _controller.isPaused
                                            ? Icons.play_arrow
                                            : Icons.pause,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (_controller.isPaused)
                            _PausedBoard(onResume: _controller.resume)
                          else
                            SudokuBoard(
                              controller: _controller,
                              onCellTap: _selectCell,
                            ),
                          const SizedBox(height: 16),
                          if (_controller.isWon)
                            _SolvedMessage(
                              time: _controller.elapsed.value,
                              mistakes: _controller.mistakes,
                              hintsUsed: _controller.hintsUsed,
                              bestTime: _controller.bestTime,
                              isNewBest: _controller.isNewBest,
                              onPlayAgain: () =>
                                  _newGame(_controller.puzzle.difficulty),
                            )
                          else
                            NumberPad(
                              enabled: !_controller.isPaused,
                              notesMode: _controller.notesMode,
                              onNumber: _controller.enter,
                              onUndo: _controller.canUndo
                                  ? _controller.undo
                                  : null,
                              onRedo: _controller.canRedo
                                  ? _controller.redo
                                  : null,
                              onToggleNotes: _controller.toggleNotesMode,
                              onErase: _controller.erase,
                              onHint: _controller.hint,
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

/// Stands in for the board while paused, at the same size, so the puzzle
/// can't be studied with the clock stopped.
class _PausedBoard extends StatelessWidget {
  const _PausedBoard({required this.onResume});

  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AspectRatio(
      aspectRatio: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          border: Border.all(color: theme.colorScheme.onSurface, width: 2),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Paused', style: theme.textTheme.headlineSmall),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onResume,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Resume'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ElapsedTime extends StatelessWidget {
  const _ElapsedTime({required this.elapsed});

  final ValueListenable<Duration> elapsed;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.timer_outlined, size: 18),
        const SizedBox(width: 4),
        ValueListenableBuilder(
          valueListenable: elapsed,
          builder: (context, value, _) => Text(
            formatElapsed(value),
            key: const ValueKey('elapsed-time'),
            style: style,
          ),
        ),
      ],
    );
  }
}

class _SolvedMessage extends StatelessWidget {
  const _SolvedMessage({
    required this.time,
    required this.mistakes,
    required this.hintsUsed,
    required this.bestTime,
    required this.isNewBest,
    required this.onPlayAgain,
  });

  final Duration time;
  final int mistakes;
  final int hintsUsed;
  final Duration? bestTime;
  final bool isNewBest;
  final VoidCallback onPlayAgain;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final bestTime = this.bestTime;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('You solved it!', style: textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(
          [
            'Time: ${formatElapsed(time)}',
            if (mistakes > 0) 'Mistakes: $mistakes',
            if (hintsUsed > 0) 'Hints: $hintsUsed',
          ].join(' · '),
          style: textTheme.bodyLarge,
        ),
        if (isNewBest)
          Text(
            'New best time!',
            style: textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
          )
        else if (bestTime != null)
          Text('Best: ${formatElapsed(bestTime)}', style: textTheme.bodyMedium),
        if (hintsUsed > 0)
          Text(
            'Solve without hints to set a best time.',
            style: textTheme.bodySmall,
          ),
        const SizedBox(height: 12),
        FilledButton(onPressed: onPlayAgain, child: const Text('Play again')),
      ],
    );
  }
}
