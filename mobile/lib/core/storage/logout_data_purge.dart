import 'local_store.dart';
import 'secure_session_store.dart';

/// Logout purge orchestration (RF-005, D03): the caller first shows the
/// exact `PENDING_SYNC` count returned by [pendingSyncCount], then calls
/// [purge], which destroys the secure session and every private local
/// table so the next user on this phone sees nothing of the previous one.
class LogoutDataPurge {
  LogoutDataPurge({
    required this.localStore,
    required this.secureSessionStore,
  });

  final LocalStore localStore;
  final SecureSessionStore secureSessionStore;

  Future<int> pendingSyncCount() => localStore.pendingSyncCount();

  /// Purges everything; returns how many check-ins were still pending
  /// (already warned to the user by the caller before invoking this).
  Future<int> purge() async {
    final pending = await localStore.pendingSyncCount();
    await localStore.purgeAllUserData();
    await secureSessionStore.clearSession();
    return pending;
  }
}
