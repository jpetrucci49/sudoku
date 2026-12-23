import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudoku/game/game.dart';
import 'package:sudoku/main.dart';
import 'package:sudoku/storage/game_store.dart';
import 'package:sudoku/ui/game_controller.dart';
import 'package:sudoku/ui/game_screen.dart';

import '../game/fixtures.dart';

Finder _cell(int row, int col) => find.byKey(ValueKey('cell-$row-$col'));

Finder _cellText(int row, int col, String text) =>
    find.descendant(of: _cell(row, col), matching: find.text(text));

Finder _elapsedText(String text) => find.descendant(
  of: find.byKey(const ValueKey('elapsed-time')),
  matching: find.text(text),
  matchRoot: true,
);

Future<GameController> _pumpGame(WidgetTester tester, Board givens) async {
  final controller = GameController.withPuzzle(
    Puzzle(givens: givens, solution: solution, difficulty: Difficulty.easy),
  );
  addTearDown(controller.dispose);
  await tester.pumpWidget(SudokuApp(home: GameScreen(controller: controller)));
  return controller;
}

void main() {
  testWidgets('starts a new game with a full board and number pad', (
    tester,
  ) async {
    await tester.pumpWidget(const SudokuApp());

    expect(find.text('Easy'), findsOneWidget);
    for (var row = 0; row < Board.size; row++) {
      for (var col = 0; col < Board.size; col++) {
        expect(_cell(row, col), findsOneWidget);
      }
    }
    for (var digit = 1; digit <= Board.size; digit++) {
      expect(find.byKey(ValueKey('pad-$digit')), findsOneWidget);
    }
  });

  for (final size in [const Size(360, 640), const Size(640, 360)]) {
    testWidgets('fits a ${size.width.toInt()}x${size.height.toInt()} screen', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await _pumpGame(tester, puzzle);

      expect(tester.takeException(), isNull);
      expect(_cell(8, 8), findsOneWidget);
    });
  }

  testWidgets('shows the givens', (tester) async {
    await _pumpGame(tester, puzzle);

    expect(_cellText(0, 0, '5'), findsOneWidget);
    expect(_cellText(8, 8, '9'), findsOneWidget);
  });

  testWidgets('tapping a cell and a number pad button enters the value', (
    tester,
  ) async {
    await _pumpGame(tester, puzzle);

    await tester.tap(_cell(0, 2));
    await tester.tap(find.byKey(const ValueKey('pad-4')));
    await tester.pump();
    expect(_cellText(0, 2, '4'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('pad-erase')));
    await tester.pump();
    expect(_cellText(0, 2, '4'), findsNothing);
  });

  testWidgets('the keyboard enters, erases, and moves the selection', (
    tester,
  ) async {
    final controller = await _pumpGame(tester, puzzle);

    await tester.tap(_cell(0, 2));
    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await tester.pump();
    expect(_cellText(0, 2, '4'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(_cellText(0, 2, '4'), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.numpad6);
    await tester.pump();
    expect(controller.selected, (row: 0, col: 3));
    expect(_cellText(0, 3, '6'), findsOneWidget);
  });

  testWidgets('solving the puzzle shows a win message with the time', (
    tester,
  ) async {
    await _pumpGame(tester, solution.withValue(0, 0, 0));
    await tester.pump(const Duration(seconds: 65));

    await tester.tap(_cell(0, 0));
    await tester.tap(find.byKey(const ValueKey('pad-5')));
    await tester.pump();

    expect(find.text('You solved it!'), findsOneWidget);
    expect(find.text('Time: 1:05'), findsOneWidget);
    expect(find.byKey(const ValueKey('pad-5')), findsNothing);
  });

  testWidgets('the hint button and H key fill the selected cell', (
    tester,
  ) async {
    await _pumpGame(tester, puzzle);

    await tester.tap(_cell(0, 2));
    await tester.tap(find.byKey(const ValueKey('pad-hint')));
    await tester.pump();
    expect(_cellText(0, 2, '${solution.valueAt(0, 2)}'), findsOneWidget);

    await tester.tap(_cell(0, 3));
    await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
    await tester.pump();
    expect(_cellText(0, 3, '${solution.valueAt(0, 3)}'), findsOneWidget);
  });

  testWidgets('notes mode adds pencil marks from the pad and keyboard', (
    tester,
  ) async {
    final controller = await _pumpGame(tester, puzzle);

    await tester.tap(_cell(0, 2));
    await tester.tap(find.byKey(const ValueKey('pad-notes')));
    await tester.pump();
    expect(controller.notesMode, isTrue);

    await tester.tap(find.byKey(const ValueKey('pad-1')));
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.pump();
    expect(_cellText(0, 2, '1'), findsOneWidget);
    expect(_cellText(0, 2, '2'), findsOneWidget);
    expect(controller.board.isEmptyAt(0, 2), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
    await tester.pump();
    expect(controller.notesMode, isFalse);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await tester.pump();
    expect(_cellText(0, 2, '4'), findsOneWidget);
    expect(_cellText(0, 2, '1'), findsNothing);
  });

  testWidgets('pausing hides the board and stops the clock', (tester) async {
    final controller = await _pumpGame(tester, puzzle);
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    expect(find.text('Paused'), findsOneWidget);
    expect(_cell(0, 0), findsNothing);
    final padButton = tester.widget<FilledButton>(
      find.byKey(const ValueKey('pad-1')),
    );
    expect(padButton.onPressed, isNull);

    await tester.pump(const Duration(seconds: 5));
    expect(_elapsedText('0:01'), findsOneWidget);

    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.text('Paused'), findsNothing);
    expect(_cell(0, 0), findsOneWidget);
    expect(controller.isTimerRunning, isTrue);
  });

  testWidgets('the P key toggles pause', (tester) async {
    final controller = await _pumpGame(tester, puzzle);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
    await tester.pump();
    expect(controller.isPaused, isTrue);
    expect(find.byTooltip('Resume'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
    await tester.pump();
    expect(controller.isPaused, isFalse);
  });

  testWidgets('the win message includes hints used', (tester) async {
    await _pumpGame(tester, solution.withValue(0, 0, 0));

    await tester.tap(find.byKey(const ValueKey('pad-hint')));
    await tester.pump();

    expect(find.text('Time: 0:00 · Hints: 1'), findsOneWidget);
    expect(
      find.text('Solve without hints to set a best time.'),
      findsOneWidget,
    );
  });

  testWidgets('the undo and redo buttons revert and reapply moves', (
    tester,
  ) async {
    await _pumpGame(tester, puzzle);
    TextButton button(String key) => tester.widget<TextButton>(
      find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(TextButton),
      ),
    );
    expect(button('pad-undo').onPressed, isNull);

    await tester.tap(_cell(0, 2));
    await tester.tap(find.byKey(const ValueKey('pad-4')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pad-undo')));
    await tester.pump();
    expect(_cellText(0, 2, '4'), findsNothing);
    expect(button('pad-undo').onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('pad-redo')));
    await tester.pump();
    expect(_cellText(0, 2, '4'), findsOneWidget);
  });

  testWidgets('Ctrl/Cmd+Z undoes and Shift+Ctrl/Cmd+Z redoes', (tester) async {
    final controller = await _pumpGame(tester, puzzle);
    await tester.tap(_cell(0, 2));
    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    expect(controller.board.valueAt(0, 2), 0);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(controller.board.valueAt(0, 2), 4);
  });

  testWidgets('shortcuts with Ctrl/Cmd do not enter digits or hints', (
    tester,
  ) async {
    final controller = await _pumpGame(tester, puzzle);
    await tester.tap(_cell(0, 2));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);

    expect(controller.board, puzzle);
    expect(controller.hintsUsed, 0);
  });

  testWidgets('shows the mistake count', (tester) async {
    await _pumpGame(tester, puzzle);
    expect(find.text('Mistakes: 0'), findsOneWidget);

    await tester.tap(_cell(0, 2));
    await tester.tap(find.byKey(const ValueKey('pad-1')));
    await tester.pump();

    expect(find.text('Mistakes: 1'), findsOneWidget);
  });

  testWidgets('the win message shows a new best time', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = GameStore(await SharedPreferences.getInstance());
    final controller = GameController.withPuzzle(
      Puzzle(
        givens: solution.withValue(0, 0, 0),
        solution: solution,
        difficulty: Difficulty.easy,
      ),
      store: store,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      SudokuApp(home: GameScreen(controller: controller)),
    );

    await tester.tap(_cell(0, 0));
    await tester.tap(find.byKey(const ValueKey('pad-1')));
    await tester.tap(find.byKey(const ValueKey('pad-5')));
    await tester.pump();

    expect(find.text('Time: 0:00 · Mistakes: 1'), findsOneWidget);
    expect(find.text('New best time!'), findsOneWidget);
  });

  testWidgets('the win message shows the best time to beat', (tester) async {
    SharedPreferences.setMockInitialValues({'best_time_easy': 0});
    final store = GameStore(await SharedPreferences.getInstance());
    final controller = GameController.withPuzzle(
      Puzzle(
        givens: solution.withValue(0, 0, 0),
        solution: solution,
        difficulty: Difficulty.easy,
      ),
      store: store,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      SudokuApp(home: GameScreen(controller: controller)),
    );
    await tester.pump(const Duration(seconds: 3));

    await tester.tap(_cell(0, 0));
    await tester.tap(find.byKey(const ValueKey('pad-5')));
    await tester.pump();

    expect(find.text('Best: 0:00'), findsOneWidget);
    expect(find.text('New best time!'), findsNothing);
  });

  testWidgets('shows the elapsed time counting up', (tester) async {
    await _pumpGame(tester, puzzle);
    expect(_elapsedText('0:00'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    expect(_elapsedText('0:02'), findsOneWidget);
  });

  testWidgets('pauses the timer while the app is in the background', (
    tester,
  ) async {
    final controller = await _pumpGame(tester, puzzle);
    await tester.pump(const Duration(seconds: 1));

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump(const Duration(seconds: 5));
    expect(controller.elapsed.value, const Duration(seconds: 1));

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 2));
    expect(controller.elapsed.value, const Duration(seconds: 3));
  });

  testWidgets('resumes the saved game from the store', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = GameStore(await SharedPreferences.getInstance());
    await store.save(
      SavedGame(
        puzzle: Puzzle(
          givens: puzzle,
          solution: solution,
          difficulty: Difficulty.medium,
        ),
        board: puzzle.withValue(0, 2, 4),
        elapsed: const Duration(minutes: 2),
      ),
    );

    await tester.pumpWidget(SudokuApp(home: GameScreen(store: store)));

    expect(find.text('Medium'), findsOneWidget);
    expect(_cellText(0, 2, '4'), findsOneWidget);
    expect(_elapsedText('2:00'), findsOneWidget);
  });

  testWidgets('asks before discarding progress for a new game', (tester) async {
    final controller = await _pumpGame(tester, puzzle);
    await tester.tap(_cell(0, 2));
    await tester.tap(find.byKey(const ValueKey('pad-4')));

    await tester.tap(find.byTooltip('New game'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hard'));
    await tester.pumpAndSettle();
    expect(find.text('Start a new game?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(controller.board.valueAt(0, 2), 4);

    await tester.tap(find.byTooltip('New game'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hard'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'New game'));
    await tester.pumpAndSettle();
    expect(controller.puzzle.difficulty, Difficulty.hard);
    expect(find.text('Hard'), findsOneWidget);
  });
}
