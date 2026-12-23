import 'dart:async';
import 'dart:convert';

import 'package:sudoku/sync/sync_backend.dart';

/// An in-memory [SyncBackend]. Accepts [validCode] for any email.
class FakeSyncBackend implements SyncBackend {
  FakeSyncBackend({this.email, this.remote});

  static const validCode = '123456';

  @override
  String? email;

  /// The account's stored progress, as the server would return it.
  Map<String, Object?>? remote;

  /// When set, network calls throw this.
  SyncException? failure;

  String? codeSentTo;
  int pushCount = 0;

  final _emailChanges = StreamController<String?>.broadcast();

  /// Simulates the server signing the account in or out, such as when a
  /// session expires.
  void changeEmail(String? email) {
    this.email = email;
    _emailChanges.add(email);
  }

  @override
  Stream<String?> get emailChanges => _emailChanges.stream;

  @override
  Future<void> sendCode(String email) async {
    _checkFailure();
    codeSentTo = email;
  }

  @override
  Future<void> verifyCode(String email, String code) async {
    _checkFailure();
    if (code != validCode) {
      throw const SyncException('Token has expired or is invalid');
    }
    this.email = email;
  }

  @override
  Future<void> signOut() async {
    email = null;
  }

  @override
  Future<Map<String, Object?>?> fetch() async {
    _checkFailure();
    return _copy(remote);
  }

  @override
  Future<void> push(Map<String, Object?> progress) async {
    _checkFailure();
    pushCount++;
    remote = _copy(progress);
  }

  void _checkFailure() {
    if (failure case final failure?) throw failure;
  }

  /// Round-trips through JSON, as data sent to and from a server would.
  static Map<String, Object?>? _copy(Map<String, Object?>? json) => json == null
      ? null
      : jsonDecode(jsonEncode(json)) as Map<String, Object?>;
}
