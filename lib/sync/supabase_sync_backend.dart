import 'package:supabase_flutter/supabase_flutter.dart';

import 'sync_backend.dart';

/// Syncs through a Supabase project: email one-time codes for sign-in and one
/// row per account in the `progress` table (see supabase/schema.sql).
class SupabaseSyncBackend implements SyncBackend {
  SupabaseSyncBackend(this._client);

  static const _table = 'progress';

  final SupabaseClient _client;

  GoTrueClient get _auth => _client.auth;

  @override
  String? get email => _auth.currentUser?.email;

  @override
  Stream<String?> get emailChanges =>
      _auth.onAuthStateChange.map((state) => state.session?.user.email);

  @override
  Future<void> sendCode(String email) =>
      _guard(() => _auth.signInWithOtp(email: email));

  @override
  Future<void> verifyCode(String email, String code) => _guard(
    () => _auth.verifyOTP(type: OtpType.email, email: email, token: code),
  );

  @override
  Future<void> signOut() => _guard(_auth.signOut);

  @override
  Future<Map<String, Object?>?> fetch() => _guard(() async {
    final row = await _client.from(_table).select('data').maybeSingle();
    return row?['data'] as Map<String, Object?>?;
  });

  @override
  Future<void> push(Map<String, Object?> progress) => _guard(() async {
    final userId = _auth.currentUser?.id;
    if (userId == null) throw const SyncException('Sign in to sync.');
    await _client.from(_table).upsert({
      'user_id': userId,
      'data': progress,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  });

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on SyncException {
      rethrow;
    } on AuthException catch (e) {
      throw SyncException(e.message);
    } on PostgrestException catch (e) {
      throw SyncException(e.message);
    } catch (_) {
      throw const SyncException(
        "Couldn't reach the sync server. Check your connection.",
      );
    }
  }
}
