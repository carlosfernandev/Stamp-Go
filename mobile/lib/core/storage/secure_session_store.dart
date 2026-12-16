import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Signed-in session kept only in the OS secure storage (Android
/// Keystore via `flutter_secure_storage`), never in plain preferences
/// or next to domain data (SAD/03 §3.2, RNF07).
class SecureSession {
  const SecureSession({
    required this.accessToken,
    required this.userId,
    required this.email,
    required this.fullName,
    required this.expiresAtUtc,
  });

  final String accessToken;
  final String userId;
  final String email;
  final String fullName;

  /// ISO-8601 UTC (`...Z`) expiry of the access token.
  final String expiresAtUtc;

  bool isExpiredAt(DateTime nowUtc) =>
      !DateTime.parse(expiresAtUtc).toUtc().isAfter(nowUtc.toUtc());
}

/// `secure-session-store` datasource: the session and nothing else.
class SecureSessionStore {
  SecureSessionStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _storage;

  static const String _kAccessToken = 'auth.access_token';
  static const String _kUserId = 'auth.user_id';
  static const String _kEmail = 'auth.email';
  static const String _kFullName = 'auth.full_name';
  static const String _kExpiresAt = 'auth.expires_at_utc';

  Future<void> saveSession(SecureSession session) async {
    await _storage.write(key: _kAccessToken, value: session.accessToken);
    await _storage.write(key: _kUserId, value: session.userId);
    await _storage.write(key: _kEmail, value: session.email);
    await _storage.write(key: _kFullName, value: session.fullName);
    await _storage.write(key: _kExpiresAt, value: session.expiresAtUtc);
  }

  /// The stored session, or null when it is missing/incomplete (cold
  /// start without a valid session must fall back to S01, P04).
  Future<SecureSession?> readSession() async {
    final token = await _storage.read(key: _kAccessToken);
    final userId = await _storage.read(key: _kUserId);
    final email = await _storage.read(key: _kEmail);
    final fullName = await _storage.read(key: _kFullName);
    final expiresAt = await _storage.read(key: _kExpiresAt);
    if (token == null ||
        userId == null ||
        email == null ||
        fullName == null ||
        expiresAt == null) {
      return null;
    }
    return SecureSession(
      accessToken: token,
      userId: userId,
      email: email,
      fullName: fullName,
      expiresAtUtc: expiresAt,
    );
  }

  Future<void> clearSession() async {
    await _storage.delete(key: _kAccessToken);
    await _storage.delete(key: _kUserId);
    await _storage.delete(key: _kEmail);
    await _storage.delete(key: _kFullName);
    await _storage.delete(key: _kExpiresAt);
  }
}
