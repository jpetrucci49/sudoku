import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudoku/game/game.dart';
import 'package:sudoku/storage/game_store.dart';
import 'package:sudoku/sync/progress.dart';
import 'package:sudoku/sync/sync_backend.dart';
import 'package:sudoku/sync/sync_controller.dart';

import '../game/fixtures.dart';
import 'fake_sync_backend.dart';

SavedGame _game(Board board, {Board? givens}) => SavedGame(
  puzzle: Puzzle(
    givens: givens ?? puzzle,
    solution: solution,
    difficulty: Difficulty.easy,
  ),
  board: board,
  elapsed: const Duration(minutes: 1),
);

/// Lets pending timers and futures with zero delay run.
Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 5));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final past = DateTime.utc(2020);
  final future = DateTime.utc(2030);
  final localGame = _game(puzzle.withValue(0, 2, 4));
  final remoteGame = _game(puzzle.withValue(0, 3, 6));

  late GameStore store;
  late FakeSyncBackend backend;
  late SyncController sync;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = GameStore(await SharedPreferences.getInstance());
    backend = FakeSyncBackend(email: 'player@example.com');
    sync = SyncController(
      store: store,
      backend: backend,
      pushDelay: Duration.zero,
    );
  });

  tearDown(() => sync.dispose());

  Progress remoteProgress() => Progress.fromJson(backend.remote!);

  test('does nothing while signed out', () async {
    backend.email = null;
    sync = SyncController(store: store, backend: backend);
    await store.save(localGame);

    await sync.sync();

    expect(sync.isSignedIn, isFalse);
    expect(backend.remote, isNull);
  });

  test('pushes local progress to an empty account', () async {
    await store.save(localGame);
    await store.saveBestTime(Difficulty.easy, const Duration(seconds: 80));

    await sync.sync();

    expect(remoteProgress().game!.board, localGame.board);
    expect(remoteProgress().bestTimes, {
      Difficulty.easy: const Duration(seconds: 80),
    });
    expect(sync.lastSyncedAt, isNotNull);
    expect(sync.error, isNull);
  });

  test('pulls a newer game from the account and announces it', () async {
    await store.save(localGame);
    backend.remote = Progress(game: remoteGame, gameUpdatedAt: future).toJson();
    final announced = <SavedGame?>[];
    sync.remoteGames.listen(announced.add);

    await sync.sync();
    await _settle();

    expect(store.load()!.board, remoteGame.board);
    expect(announced.single!.board, remoteGame.board);
    expect(backend.pushCount, 0);
  });

  test('announces a game finished on another device as null', () async {
    await store.save(localGame);
    backend.remote = Progress(gameUpdatedAt: future).toJson();
    final announced = <SavedGame?>[];
    sync.remoteGames.listen(announced.add);

    await sync.sync();
    await _settle();

    expect(store.load(), isNull);
    expect(announced, [null]);
  });

  test('keeps a newer local game and pushes it', () async {
    backend.remote = Progress(game: remoteGame, gameUpdatedAt: past).toJson();
    await store.save(localGame);

    await sync.sync();

    expect(store.load()!.board, localGame.board);
    expect(remoteProgress().game!.board, localGame.board);
  });

  test('merges best times in both directions', () async {
    await store.saveBestTime(Difficulty.easy, const Duration(seconds: 70));
    await store.saveBestTime(Difficulty.hard, const Duration(minutes: 30));
    backend.remote = Progress(
      bestTimes: const {
        Difficulty.easy: Duration(seconds: 90),
        Difficulty.hard: Duration(minutes: 20),
      },
    ).toJson();

    await sync.sync();

    expect(store.bestTime(Difficulty.hard), const Duration(minutes: 20));
    expect(remoteProgress().bestTimes, {
      Difficulty.easy: const Duration(seconds: 70),
      Difficulty.hard: const Duration(minutes: 20),
    });
  });

  test('does not push when nothing changed', () async {
    await store.save(localGame);
    await sync.sync();
    final pushes = backend.pushCount;

    await sync.sync();

    expect(backend.pushCount, pushes);
  });

  test('replaces unreadable account data with local progress', () async {
    backend.remote = {'version': 99};
    await store.save(localGame);

    await sync.sync();

    expect(remoteProgress().game!.board, localGame.board);
  });

  test('records failures and clears them after a successful sync', () async {
    backend.failure = const SyncException('offline');

    await sync.sync();
    expect(sync.error, 'offline');
    expect(sync.isSyncing, isFalse);

    backend.failure = null;
    await sync.sync();
    expect(sync.error, isNull);
  });

  test('syncs shortly after a local change once started', () async {
    sync.start();
    await _settle();

    await store.save(localGame);
    await _settle();

    expect(remoteProgress().game!.board, localGame.board);
  });

  group('signing in', () {
    setUp(() {
      backend.email = null;
      sync = SyncController(
        store: store,
        backend: backend,
        pushDelay: Duration.zero,
      );
    });

    test('sends a code and verifies it', () async {
      await sync.sendCode(' player@example.com ');
      expect(backend.codeSentTo, 'player@example.com');

      await sync.verifyCode('player@example.com', FakeSyncBackend.validCode);

      expect(sync.isSignedIn, isTrue);
      expect(sync.email, 'player@example.com');
    });

    test('rejects a wrong code', () async {
      await expectLater(
        sync.verifyCode('player@example.com', '000000'),
        throwsA(isA<SyncException>()),
      );
      expect(sync.isSignedIn, isFalse);
    });

    test("an untouched local game gives way to the account's game", () async {
      // A new device starts a fresh game, saved more recently than the
      // account's game.
      await store.save(_game(puzzle));
      backend.remote = Progress(game: remoteGame, gameUpdatedAt: past).toJson();

      await sync.verifyCode('player@example.com', FakeSyncBackend.validCode);

      expect(store.load()!.board, remoteGame.board);
    });

    test('a newer local game with moves is kept', () async {
      await store.save(localGame);
      backend.remote = Progress(game: remoteGame, gameUpdatedAt: past).toJson();

      await sync.verifyCode('player@example.com', FakeSyncBackend.validCode);

      expect(store.load()!.board, localGame.board);
      expect(remoteProgress().game!.board, localGame.board);
    });
  });

  test('signOut stops syncing', () async {
    await sync.sync();

    await sync.signOut();

    expect(sync.isSignedIn, isFalse);
    expect(sync.lastSyncedAt, isNull);
  });

  test('follows sign-outs reported by the backend', () async {
    sync.start();
    await _settle();

    backend.changeEmail(null);
    await _settle();

    expect(sync.isSignedIn, isFalse);
  });
}
