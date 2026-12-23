import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudoku/game/game.dart';
import 'package:sudoku/main.dart';
import 'package:sudoku/storage/game_store.dart';
import 'package:sudoku/sync/progress.dart';
import 'package:sudoku/sync/sync_controller.dart';
import 'package:sudoku/ui/game_controller.dart';
import 'package:sudoku/ui/game_screen.dart';

import '../game/fixtures.dart';
import '../sync/fake_sync_backend.dart';

void main() {
  late FakeSyncBackend backend;
  late SyncController sync;
  late GameController controller;

  Future<void> pumpApp(WidgetTester tester, {String? email}) async {
    SharedPreferences.setMockInitialValues({});
    final store = GameStore(await SharedPreferences.getInstance());
    backend = FakeSyncBackend(email: email);
    sync = SyncController(store: store, backend: backend);
    addTearDown(sync.dispose);
    controller = GameController.withPuzzle(
      Puzzle(givens: puzzle, solution: solution, difficulty: Difficulty.easy),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      SudokuApp(
        home: GameScreen(controller: controller),
        sync: sync,
      ),
    );
  }

  testWidgets('hides the sync button when sync is not set up', (tester) async {
    await tester.pumpWidget(const SudokuApp());

    expect(find.byKey(const ValueKey('sync-button')), findsNothing);
  });

  testWidgets('signs in with an emailed code', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Sync across devices'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('sync-email')),
      'player@example.com',
    );
    await tester.tap(find.text('Send code'));
    await tester.pump();
    expect(backend.codeSentTo, 'player@example.com');
    expect(
      find.text('We sent a sign-in code to player@example.com.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey('sync-code')),
      FakeSyncBackend.validCode,
    );
    await tester.tap(find.text('Verify'));
    await tester.pump();

    expect(find.text('Signed in as player@example.com'), findsOneWidget);
    expect(find.byTooltip('Synced'), findsOneWidget);
  });

  testWidgets('rejects an invalid email and a wrong code', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Sync across devices'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('sync-email')), 'nope');
    await tester.tap(find.text('Send code'));
    await tester.pump();
    expect(find.text('Enter a valid email address.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('sync-email')),
      'player@example.com',
    );
    await tester.tap(find.text('Send code'));
    await tester.pump();
    await tester.enterText(find.byKey(const ValueKey('sync-code')), '000000');
    await tester.tap(find.text('Verify'));
    await tester.pump();

    expect(find.text('Token has expired or is invalid'), findsOneWidget);
    expect(sync.isSignedIn, isFalse);
  });

  testWidgets('signed in, shows status and signs out', (tester) async {
    await pumpApp(tester, email: 'player@example.com');

    await tester.tap(find.byKey(const ValueKey('sync-button')));
    await tester.pumpAndSettle();
    expect(find.text('Not synced yet'), findsOneWidget);

    await tester.tap(find.text('Sync now'));
    await tester.pump();
    expect(find.textContaining('Last synced at'), findsOneWidget);

    await tester.tap(find.text('Sign out'));
    await tester.pump();
    expect(sync.isSignedIn, isFalse);
    expect(find.text('Sync across devices'), findsOneWidget);
  });

  testWidgets('loads a newer game synced from another device', (tester) async {
    await pumpApp(tester, email: 'player@example.com');
    backend.remote = Progress(
      game: SavedGame(
        puzzle: controller.puzzle,
        board: puzzle.withValue(0, 2, 4),
        elapsed: const Duration(minutes: 3),
      ),
      gameUpdatedAt: DateTime.utc(2030),
    ).toJson();

    await sync.sync();
    await tester.pump();

    expect(controller.board.valueAt(0, 2), 4);
    expect(controller.elapsed.value, const Duration(minutes: 3));
    expect(
      find.text('Picked up your game from another device.'),
      findsOneWidget,
    );
  });
}
