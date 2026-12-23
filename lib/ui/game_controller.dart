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
/// once solved, and solves without hints are checked against the best time.
/// The undo history lasts only as long as the controller.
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
    _restoreSavedGame(saved);
  }

  static const _autosaveSeconds = 10;

  final GameStore? _store;
  final Random _random;
  late Puzzle _puzzle;
  late Board _board;
  Cell? _selected;
  Set<Cell> _conflicts = const {};
  bool _isWon = false;
  int _hintsUsed = 0;
  int _mistakes = 0;
  bool _isNewBest = false;
  PencilMarks _pencilMarks = const PencilMarks.empty();
  bool _notesMode = false;
  bool _isPaused = false;
  final _undoStack = <_Snapshot>[];
  final _redoStack = <_Snapshot>[];
  final _elapsed = ValueNotifier(Duration.zero);
  Timer? _ticker;

  Puzzle get puzzle => _puzzle;

  /// The givens plus the player's entries.
  Board get board => _board;

  Cell? get selected => _selected;

  /// Cells whose value repeats in their row, column, or box.
  Set<Cell> get conflicts => _conflicts;

  bool get isWon => _isWon;

  /// Whether the player paused the game. The board is hidden and moves are
  /// ignored until [resume].
  bool get isPaused => _isPaused;

  int get hintsUsed => _hintsUsed;

  /// Values entered that didn't match the solution. Undoing a mistake doesn't
  /// take it back.
  int get mistakes => _mistakes;

  /// The fastest solve recorded for this puzzle's difficulty, including this
  /// one once it's solved, or `null` if there is none or no store.
  Duration? get bestTime => _store?.bestTime(_puzzle.difficulty);

  /// Whether solving this puzzle set a new best time.
  bool get isNewBest => _isNewBest;

  bool get canUndo => !_isLocked && _undoStack.isNotEmpty;

  bool get canRedo => !_isLocked && _redoStack.isNotEmpty;

  PencilMarks get pencilMarks => _pencilMarks;

  /// Whether [enter] toggles pencil marks instead of placing values.
  bool get notesMode => _notesMode;

  /// Whether the player has entered any values or notes on this puzzle.
  bool get hasProgress =>
      _board.filledCount > _puzzle.givens.filledCount || !_pencilMarks.isEmpty;

  /// Time spent on this puzzle while the timer was running. Updates every
  /// second, separately from other changes, so only the clock rebuilds.
  ValueListenable<Duration> get elapsed => _elapsed;

  bool get isTimerRunning => _ticker != null;

  bool isGiven(int row, int col) => !_puzzle.givens.isEmptyAt(row, col);

  SavedGame toSavedGame() => SavedGame(
    puzzle: _puzzle,
    board: _board,
    elapsed: _elapsed.value,
    hintsUsed: _hintsUsed,
    mistakes: _mistakes,
    pencilMarks: _pencilMarks,
  );

  /// Starts or resumes the timer. Does nothing while the player has paused
  /// or once the puzzle is solved.
  void startTimer() {
    if (_isWon || _isPaused || _ticker != null) return;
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

  /// Stops the timer and locks the board until [resume]. Unlike [pauseTimer],
  /// which follows the app going to the background, this is the player's
  /// choice and holds until they resume.
  void pause() {
    if (_isWon || _isPaused) return;
    _isPaused = true;
    pauseTimer();
    notifyListeners();
  }

  void resume() {
    if (!_isPaused) return;
    _isPaused = false;
    startTimer();
    notifyListeners();
  }

  void togglePause() => _isPaused ? resume() : pause();

  /// Replaces the current game with a new puzzle and restarts the timer.
  void newGame(Difficulty difficulty) {
    _start(generatePuzzle(difficulty, random: _random));
    _persist();
    startTimer();
    notifyListeners();
  }

  /// Switches to [saved], such as a newer game synced from another device.
  /// Keeps the timer and pause state as they were, and doesn't save, since
  /// [saved] already came from storage.
  void loadSavedGame(SavedGame saved) {
    final wasPaused = _isPaused;
    _restoreSavedGame(saved);
    _isPaused = wasPaused && !_isWon;
    notifyListeners();
  }

  void select(int row, int col) {
    if (_isPaused) return;
    _selected = (row: row, col: col);
    notifyListeners();
  }

  /// Moves the selection by the given offsets, stopping at the board edges.
  /// Selects the top-left cell if nothing is selected yet.
  void moveSelection(int rowDelta, int colDelta) {
    if (_isPaused) return;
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

  void toggleNotesMode() {
    _notesMode = !_notesMode;
    notifyListeners();
  }

  /// Places [value] (1-9) in the selected cell, or in notes mode toggles it
  /// as a pencil mark. Does nothing if no cell is selected, the cell is a
  /// given, or the game is paused or solved. Pencil marks only go in empty
  /// cells.
  void enter(int value) {
    RangeError.checkValueInInterval(value, 1, Board.size, 'value');
    if (_notesMode) {
      _toggleNoteInSelected(value);
    } else {
      _placeInSelected(value);
    }
  }

  /// Clears the selected cell's value, or its pencil marks if it is empty.
  void erase() {
    final cell = _selected;
    if (cell == null || !_board.isEmptyAt(cell.row, cell.col)) {
      _placeInSelected(Board.emptyCell);
      return;
    }
    if (_isLocked || _pencilMarks.at(cell.row, cell.col).isEmpty) return;
    _recordMove(cell);
    _pencilMarks = _pencilMarks.cleared(cell.row, cell.col);
    _afterMove();
  }

  /// Fills one cell from the solution and selects it. Uses the selected cell
  /// if it is empty or wrong; see [findHint] for how other cells are chosen.
  void hint() {
    if (_isLocked) return;
    final cell = findHint(_board, _puzzle.solution, preferred: _selected);
    if (cell == null) return;
    _selected = cell;
    _hintsUsed++;
    _placeInSelected(_puzzle.solution.valueAt(cell.row, cell.col));
  }

  /// Reverts the last value, erase, note, or hint and selects its cell.
  void undo() {
    if (!canUndo) return;
    _restore(_undoStack.removeLast(), saveTo: _redoStack);
  }

  /// Reapplies the last undone move.
  void redo() {
    if (!canRedo) return;
    _restore(_redoStack.removeLast(), saveTo: _undoStack);
  }

  /// Whether moves are currently ignored.
  bool get _isLocked => _isWon || _isPaused;

  void _placeInSelected(int value) {
    final cell = _selected;
    if (cell == null || _isLocked || isGiven(cell.row, cell.col)) return;
    if (_board.valueAt(cell.row, cell.col) == value) return;

    _recordMove(cell);
    _board = _board.withValue(cell.row, cell.col, value);
    if (value != Board.emptyCell) {
      _pencilMarks = _pencilMarks.placed(cell.row, cell.col, value);
      if (value != _puzzle.solution.valueAt(cell.row, cell.col)) _mistakes++;
    }
    _afterMove();
  }

  void _toggleNoteInSelected(int digit) {
    final cell = _selected;
    if (cell == null || _isLocked || !_board.isEmptyAt(cell.row, cell.col)) {
      return;
    }
    _recordMove(cell);
    _pencilMarks = _pencilMarks.toggled(cell.row, cell.col, digit);
    _afterMove();
  }

  /// Saves the state before a move on [cell] so it can be undone.
  void _recordMove(Cell cell) {
    _undoStack.add((board: _board, pencilMarks: _pencilMarks, cell: cell));
    _redoStack.clear();
  }

  void _restore(_Snapshot snapshot, {required List<_Snapshot> saveTo}) {
    saveTo.add((board: _board, pencilMarks: _pencilMarks, cell: snapshot.cell));
    _board = snapshot.board;
    _pencilMarks = snapshot.pencilMarks;
    _selected = snapshot.cell;
    _afterMove();
  }

  void _afterMove() {
    _conflicts = findConflicts(_board);
    _isWon = isSolved(_board);
    if (_isWon) {
      _ticker?.cancel();
      _ticker = null;
      _recordBestTime();
    }
    _persist();
    notifyListeners();
  }

  void _recordBestTime() {
    final store = _store;
    if (store == null || _hintsUsed > 0) return;
    final best = store.bestTime(_puzzle.difficulty);
    if (best != null && best <= _elapsed.value) return;
    _isNewBest = true;
    unawaited(store.saveBestTime(_puzzle.difficulty, _elapsed.value));
  }

  void _persist() {
    final store = _store;
    if (store == null) return;
    unawaited(_isWon ? store.clear() : store.save(toSavedGame()));
  }

  void _restoreSavedGame(SavedGame saved) {
    _start(saved.puzzle);
    _board = saved.board;
    _conflicts = findConflicts(_board);
    _isWon = isSolved(_board);
    if (_isWon) {
      _ticker?.cancel();
      _ticker = null;
    }
    _elapsed.value = saved.elapsed;
    _hintsUsed = saved.hintsUsed;
    _mistakes = saved.mistakes;
    _pencilMarks = saved.pencilMarks;
  }

  void _start(Puzzle puzzle) {
    _puzzle = puzzle;
    _board = puzzle.givens;
    _selected = null;
    _conflicts = const {};
    _isWon = false;
    _isPaused = false;
    _hintsUsed = 0;
    _mistakes = 0;
    _isNewBest = false;
    _pencilMarks = const PencilMarks.empty();
    _undoStack.clear();
    _redoStack.clear();
    _elapsed.value = Duration.zero;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _elapsed.dispose();
    super.dispose();
  }
}

/// The board and notes before a move, and the cell the move changed.
typedef _Snapshot = ({Board board, PencilMarks pencilMarks, Cell cell});
