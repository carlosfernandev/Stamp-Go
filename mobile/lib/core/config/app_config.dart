/// Compile-time environment configuration injected via `--dart-define`.
class AppConfig {
  const AppConfig._({
    required this.apiBaseUri,
    required this.configError,
  });

  /// Compile-time server URL (`--dart-define=API_BASE_URL=https://...`).
  static const String rawApiBaseUrl = String.fromEnvironment('API_BASE_URL');

  final Uri? apiBaseUri;
  final String? configError;

  bool get isValid => apiBaseUri != null && configError == null;

  /// Parses and validates [raw] without throwing uncaught exceptions.
  factory AppConfig.fromRaw(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return const AppConfig._(
        apiBaseUri: null,
        configError:
            'API_BASE_URL no configurada al compilar (--dart-define=API_BASE_URL=...).',
      );
    }

    final parsed = Uri.tryParse(trimmed);
    final hasHttpScheme =
        parsed != null && (parsed.scheme == 'http' || parsed.scheme == 'https');
    if (!hasHttpScheme || parsed.host.isEmpty) {
      return AppConfig._(
        apiBaseUri: null,
        configError: 'API_BASE_URL inválida: "$trimmed". Use http(s)://host.',
      );
    }

    return AppConfig._(apiBaseUri: parsed, configError: null);
  }

  factory AppConfig.fromEnvironment() => AppConfig.fromRaw(rawApiBaseUrl);
}
