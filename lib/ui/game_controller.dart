import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../game/game.dart';
import '../storage/game_store.dart';

/// The game in progress: the puzzle, the player's entries, the selected cell,
/// and the elapsed time. Widgets listen to it and call its methods to make
/// moves.
///
/// When given a [GameStore], the game is saved after every change and cleared
/// once solved.
class GameController extends ChangeNotifier {
  GameController({
    Difficulty difficulty = Difficulty.easy,
    this._store,
    Random? random,
  }) : _random = random ?? Random() {
    _start(generatePuzzle(difficulty, random: _random));
  }

  GameController.withPuzzle(Puzzle puzzle, {this._store, Random? random})
    : _random = random ?? Random() {
    _start(puzzle);
  }

  GameController.fromSavedGame(SavedGame saved, {this._store, Random? random})
    : _random = random ?? Random() {
    _start(saved.puzzle);
    _board = saved.board;
    _conflicts = findConflicts(_board);
    _isWon = isSolved(_board);
    _elapsed.value = saved.elapsed;
  }

  static const _autosaveSeconds = 10;

  final GameStore? _store;
  final Random _random;
  late Puzzle _puzzle;
  late Board _board;
  Cell? _selected;
  Set<Cell> _conflicts = const {};
  bool _isWon = false;
  final _elapsed = ValueNotifier(Duration.zero);
  Timer? _ticker;

  Puzzle get puzzle => _puzzle;

  /// The givens plus the player's entries.
  Board get board => _board;

  Cell? get selected => _selected;

  /// Cells whose value repeats in their row, column, or box.
  Set<Cell> get conflicts => _conflicts;

  bool get isWon => _isWon;

  /// Whether the player has entered any values on this puzzle.
  bool get hasProgress => _board.filledCount > _puzzle.givens.filledCount;

  /// Time spent on this puzzle while the timer was running. Updates every
  /// second, separately from other changes, so only the clock rebuilds.
  ValueListenable<Duration> get elapsed => _elapsed;

  bool get isTimerRunning => _ticker != null;

  bool isGiven(int row, int col) => !_puzzle.givens.isEmptyAt(row, col);

  SavedGame toSavedGame() =>
      SavedGame(puzzle: _puzzle, board: _board, elapsed: _elapsed.value);

  /// Starts or resumes the timer. Does nothing once the puzzle is solved.
  void startTimer() {
    if (_isWon || _ticker != null) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      _elapsed.value += const Duration(seconds: 1);
      // Some exits, like closing a browser tab, skip the pause that would
      // normally save the time, so save it periodically too.
      if (_elapsed.value.inSeconds % _autosaveSeconds == 0) _persist();
    });
  }

  /// Stops the timer and saves the elapsed time.
  void pauseTimer() {
    if (_ticker == null) return;
    _ticker!.cancel();
    _ticker = null;
    _persist();
  }

  /// Replaces the current game with a new puzzle and restarts the timer.
  void newGame(Difficulty difficulty) {
    _start(generatePuzzle(difficulty, random: _random));
    _persist();
    startTimer();
    notifyListeners();
  }

  void select(int row, int col) {
    _selected = (row: row, col: col);
    notifyListeners();
  }

  /// Moves the selection by the given offsets, stopping at the board edges.
  /// Selects the top-left cell if nothing is selected yet.
  void moveSelection(int rowDelta, int colDelta) {
    final current = _selected;
    if (current == null) {
      select(0, 0);
      return;
    }
    select(
      (current.row + rowDelta).clamp(0, Board.size - 1),
      (current.col + colDelta).clamp(0, Board.size - 1),
    );
  }

  /// Places [value] (1-9) in the selected cell. Does nothing if no cell is
  /// selected, the cell is a given, or the puzzle is already solved.
  void enter(int value) {
    RangeError.checkValueInInterval(value, 1, Board.size, 'value');
    _placeInSelected(value);
  }

  void erase() => _placeInSelected(Board.emptyCell);

  void _placeInSelected(int value) {
    final cell = _selected;
    if (cell == null || _isWon || isGiven(cell.row, cell.col)) return;
    if (_board.valueAt(cell.row, cell.col) == value) return;

    _board = _board.withValue(cell.row, cell.col, value);
    _conflicts = findConflicts(_board);
    _isWon = isSolved(_board);
    if (_isWon) {
      _ticker?.cancel();
      _ticker = null;
    }
    _persist();
    notifyListeners();
  }

  void _persist() {
    final store = _store;
    if (store == null) return;
    unawaited(_isWon ? store.clear() : store.save(toSavedGame()));
  }

  void _start(Puzzle puzzle) {
    _puzzle = puzzle;
    _board = puzzle.givens;
    _selected = null;
    _conflicts = const {};
    _isWon = false;
    _elapsed.value = Duration.zero;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _elapsed.dispose();
    super.dispose();
  }
}
