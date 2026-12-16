import '../../../../core/config/app_config.dart';
import '../../../../core/connectivity/connectivity_probe.dart';
import '../../../../core/storage/local_database.dart';
import '../../../../core/storage/local_store.dart';
import '../../../../core/storage/logout_data_purge.dart';
import '../../../../core/storage/secure_session_store.dart';
import '../../domain/auth_failure.dart';
import '../../domain/auth_repository.dart';
import '../../domain/auth_session.dart';
import '../../domain/auth_validator.dart';
import '../datasources/remote_auth_datasource.dart';

/// Coordinates probe + remote API + secure/local storage.
///
/// Initial auth is a server-authoritative write (RF-015): without a
/// healthy server the operation is refused with the real cause and
/// **no session is created locally**. Cold-start restore (RF-004) is
/// the opposite: it never touches the network and a valid stored
/// session survives any network absence (RN-05, P04).
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required this.remote,
    required this.probe,
    required this.secureSessionStore,
    required this.purge,
  });

  /// Production wiring from compile-time config.
  factory AuthRepositoryImpl.create(AppConfig config) {
    final localStore = LocalStore(LocalDatabase());
    final secureStore = SecureSessionStore();
    return AuthRepositoryImpl(
      remote: DioRemoteAuthDataSource.create(config),
      probe: ConnectivityProbe(config: config),
      secureSessionStore: secureStore,
      purge: LogoutDataPurge(
        localStore: localStore,
        secureSessionStore: secureStore,
      ),
    );
  }

  final RemoteAuthDataSource remote;
  final ConnectivityProbe probe;
  final SecureSessionStore secureSessionStore;
  final LogoutDataPurge purge;

  Future<void> _requireHealthyServer() async {
    final state = await probe.check();
    if (state == StampGoConnectivity.offlineNoNetwork) {
      throw AuthFailure(AuthFailureKind.offlineNoNetwork, connectivity: state);
    }
    if (state == StampGoConnectivity.remoteUnavailable) {
      throw AuthFailure(AuthFailureKind.remoteUnavailable, connectivity: state);
    }
  }

  Future<AuthSession> _persist(AuthSession session) async {
    await secureSessionStore.saveSession(
      SecureSession(
        accessToken: session.accessToken,
        userId: session.userId,
        email: session.email,
        fullName: session.fullName,
        expiresAtUtc: session.expiresAtUtc.toIso8601String(),
      ),
    );
    return session;
  }

  Future<AuthSession> _remoteOrDegraded(
    Future<AuthSession> Function() operation,
  ) async {
    try {
      return await _persist(await operation());
    } on AuthFailure catch (failure) {
      if (failure.kind == AuthFailureKind.remoteUnavailable) {
        // The network dropped between probe and request: re-classify so
        // the UI tells "sin conexión" apart from "servidor no disponible".
        final state = await probe.check();
        throw AuthFailure(failure.kind, connectivity: state);
      }
      rethrow;
    }
  }

  @override
  Future<AuthSession> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final errors = AuthValidator.validateRegistration(
      fullName: fullName,
      email: email,
      password: password,
    );
    if (errors.isNotEmpty) {
      throw AuthFailure(AuthFailureKind.validation, fieldErrors: errors);
    }
    await _requireHealthyServer();
    return _remoteOrDegraded(
      () => remote.register(
        fullName: AuthValidator.normalizeFullName(fullName),
        email: AuthValidator.normalizeEmail(email),
        password: password,
      ),
    );
  }

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final errors = AuthValidator.validateLogin(
      email: email,
      password: password,
    );
    if (errors.isNotEmpty) {
      throw AuthFailure(AuthFailureKind.validation, fieldErrors: errors);
    }
    await _requireHealthyServer();
    return _remoteOrDegraded(
      () => remote.login(
        email: AuthValidator.normalizeEmail(email),
        password: password,
      ),
    );
  }

  @override
  Future<AuthSession?> restoreSession({DateTime? nowUtc}) async {
    final stored = await secureSessionStore.readSession();
    if (stored == null) return null;
    final now = nowUtc ?? DateTime.now().toUtc();
    if (stored.isExpiredAt(now)) {
      await secureSessionStore.clearSession();
      return null;
    }
    return AuthSession(
      userId: stored.userId,
      fullName: stored.fullName,
      email: stored.email,
      accessToken: stored.accessToken,
      expiresAtUtc: DateTime.parse(stored.expiresAtUtc).toUtc(),
    );
  }

  @override
  Future<int> pendingSyncCount() => purge.pendingSyncCount();

  @override
  Future<int> logout() async {
    final stored = await secureSessionStore.readSession();
    if (stored != null) {
      await remote.logout(stored.accessToken);
    }
    // Always purge locally, even if the server never answered (RF-005).
    return purge.purge();
  }
}
