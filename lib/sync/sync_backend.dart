/// Account and storage for syncing progress, kept behind an interface so the
/// sync logic can be tested without a server.
abstract interface class SyncBackend {
  /// The signed-in account's email, or `null` when signed out.
  String? get email;

  /// Emits the new [email] whenever the account signs in or out, including
  /// when a session expires.
  Stream<String?> get emailChanges;

  /// Emails a one-time sign-in code, creating the account if needed.
  Future<void> sendCode(String email);

  Future<void> verifyCode(String email, String code);

  Future<void> signOut();

  /// The signed-in account's synced progress JSON, or `null` if none yet.
  Future<Map<String, Object?>?> fetch();

  Future<void> push(Map<String, Object?> progress);
}

/// A sync or sign-in failure, with a message to show the player.
class SyncException implements Exception {
  const SyncException(this.message);

  final String message;

  @override
  String toString() => 'SyncException: $message';
}
