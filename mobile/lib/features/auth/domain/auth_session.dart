/// Authenticated session returned by the server after register/login
/// (domain entity; persisted via `secure-session-store`, STG-09).
class AuthSession {
  const AuthSession({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.accessToken,
    required this.expiresAtUtc,
  });

  final String userId;
  final String fullName;
  final String email;
  final String accessToken;
  final DateTime expiresAtUtc;

  bool isExpiredAt(DateTime nowUtc) =>
      !expiresAtUtc.toUtc().isAfter(nowUtc.toUtc());
}
