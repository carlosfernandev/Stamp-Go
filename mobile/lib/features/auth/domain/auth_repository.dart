import 'auth_session.dart';

/// Auth use cases (domain contract). Implementations live in
/// `data/repositories/` and coordinate `remote-api`, the connectivity
/// probe and secure/local storage — never in widgets.
abstract class AuthRepository {
  /// Registers a new account against the server (RF-003). Throws
  /// `AuthFailure` on validation/conflict/degraded connectivity;
  /// never resolves a locally-invented session (RF-015).
  Future<AuthSession> register({
    required String fullName,
    required String email,
    required String password,
  });

  /// Signs in against the server (RF-003), persisting the session.
  Future<AuthSession> login({required String email, required String password});

  /// Cold-start restore (RF-004/P04): returns the stored session when it
  /// exists and has not expired, **without any network call**; an expired
  /// session is cleared and reported as null. Network failures during
  /// startup never invalidate a valid stored session (RN-05).
  Future<AuthSession?> restoreSession({DateTime? nowUtc});

  /// Exact count of check-ins still `PENDING_SYNC`, to warn before a
  /// logout purge (RF-005).
  Future<int> pendingSyncCount();

  /// Best-effort server notification, then **always** purge local data
  /// (secure session + private tables). Returns how many check-ins were
  /// still pending when purged.
  Future<int> logout();
}
