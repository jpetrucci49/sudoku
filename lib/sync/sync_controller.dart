import 'dart:async';

import 'package:flutter/widgets.dart';

import '../game/game.dart';
import '../storage/game_store.dart';
import 'progress.dart';
import 'sync_backend.dart';

/// Keeps the [GameStore] in step with the signed-in account's progress.
///
/// Each sync fetches the account's progress, merges it with the device's (see
/// [Progress.mergedWith]), saves the result locally, and pushes it back if it
/// changed. The device keeps working offline; failures only set [error].
class SyncController extends ChangeNotifier {
  SyncController({
    required this._store,
    required this._backend,
    this.pushDelay = const Duration(seconds: 5),
  }) : _email = _backend.email;

  /// How long to wait after a local change before syncing, so a burst of
  /// moves goes up together.
  final Duration pushDelay;

  final GameStore _store;
  final SyncBackend _backend;
  final _remoteGames = StreamController<SavedGame?>.broadcast();
  StreamSubscription<String?>? _emailSubscription;
  AppLifecycleListener? _lifecycleListener;
  Timer? _pushTimer;
  String? _email;
  bool _isSyncing = false;
  bool _syncAgain = false;
  DateTime? _lastSyncedAt;
  String? _error;

  String? get email => _email;

  bool get isSignedIn => _email != null;

  bool get isSyncing => _isSyncing;

  DateTime? get lastSyncedAt => _lastSyncedAt;

  /// Why the last sync failed, or `null` if it succeeded.
  String? get error => _error;

  /// Emits the synced game whenever it replaces the device's game, or `null`
  /// if the game was finished on another device.
  Stream<SavedGame?> get remoteGames => _remoteGames.stream;

  /// Starts syncing local changes shortly after they happen and whenever the
  /// app returns to the foreground, and syncs now if signed in.
  void start() {
    _store.addListener(_scheduleSync);
    _emailSubscription = _backend.emailChanges.listen(_onEmailChanged);
    _lifecycleListener = AppLifecycleListener(
      onResume: sync,
      onHide: _syncPending,
    );
    unawaited(sync());
  }

  /// Emails a sign-in code. Throws a [SyncException] if it can't be sent.
  Future<void> sendCode(String email) => _backend.sendCode(email.trim());

  /// Signs in with the emailed [code], then syncs. Throws a [SyncException]
  /// if the code is wrong or expired.
  Future<void> verifyCode(String email, String code) async {
    await _backend.verifyCode(email.trim(), code.trim());
    _email = _backend.email ?? email.trim();
    notifyListeners();
    await sync(signingIn: true);
  }

  Future<void> signOut() async {
    await _backend.signOut();
    _pushTimer?.cancel();
    _email = null;
    _lastSyncedAt = null;
    _error = null;
    notifyListeners();
  }

  /// Merges the account's progress with the device's. Does nothing when
  /// signed out; if a sync is already running, runs again after it.
  ///
  /// When [signingIn], a game with no moves yet gives way to the account's
  /// game even if it's newer, so signing in on a new device picks up where
  /// the player left off.
  Future<void> sync({bool signingIn = false}) async {
    if (!isSignedIn) return;
    if (_isSyncing) {
      _syncAgain = true;
      return;
    }
    _pushTimer?.cancel();
    _isSyncing = true;
    notifyListeners();
    try {
      final remote = await _fetch();
      final local = _store.progress;
      var merged = local.mergedWith(remote);
      if (signingIn &&
          remote.game != null &&
          !(local.game?.hasProgress ?? false)) {
        merged = Progress(
          game: remote.game,
          gameUpdatedAt: remote.gameUpdatedAt,
          bestTimes: merged.bestTimes,
        );
      }
      if (!merged.isSameAs(local)) {
        await _store.applyProgress(merged);
        if (!merged.gameUpdatedAt.isAtSameMomentAs(local.gameUpdatedAt)) {
          _remoteGames.add(merged.game);
        }
      }
      if (!merged.isSameAs(remote)) await _backend.push(merged.toJson());
      _lastSyncedAt = DateTime.now();
      _error = null;
    } on SyncException catch (e) {
      _error = e.message;
    } finally {
      _isSyncing = false;
      notifyListeners();
      if (_syncAgain) {
        _syncAgain = false;
        unawaited(sync());
      }
    }
  }

  Future<Progress> _fetch() async {
    final json = await _backend.fetch();
    if (json == null) return Progress();
    try {
      return Progress.fromJson(json);
    } on FormatException {
      // Unreadable remote data is replaced by the device's progress.
      return Progress();
    }
  }

  void _scheduleSync() {
    if (!isSignedIn) return;
    _pushTimer?.cancel();
    _pushTimer = Timer(pushDelay, sync);
  }

  /// Syncs right away if a local change is waiting, since the app may not
  /// get to run again for a while.
  void _syncPending() {
    if (_pushTimer?.isActive ?? false) unawaited(sync());
  }

  void _onEmailChanged(String? email) {
    if (email == _email) return;
    _email = email;
    if (email == null) {
      _pushTimer?.cancel();
      _lastSyncedAt = null;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _pushTimer?.cancel();
    _store.removeListener(_scheduleSync);
    unawaited(_emailSubscription?.cancel());
    _lifecycleListener?.dispose();
    unawaited(_remoteGames.close());
    super.dispose();
  }
}
