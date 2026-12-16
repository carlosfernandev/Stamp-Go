/// Preventive client-side validation (mirror of the server contract in
/// `validation-catalog.md`): fullName 2..80 letters/spaces/apostrophe/
/// hyphen, email ≤ 120 normalized (trim + lowercase), password 8..72.
/// Violations return per-field messages identical in spirit to the
/// authoritative server 422 envelope.
class AuthValidator {
  const AuthValidator._();

  static final RegExp _emailRe = RegExp(
    r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+$",
  );

  static String normalizeFullName(String value) => value
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .join(' ');

  static String normalizeEmail(String value) => value.trim().toLowerCase();

  static Map<String, String> validateRegistration({
    required String fullName,
    required String email,
    required String password,
  }) {
    final errors = <String, String>{};
    final name = normalizeFullName(fullName);
    if (name.length < 2 || name.length > 80) {
      errors['fullName'] =
          'El nombre completo debe tener entre 2 y 80 caracteres.';
    } else if (name.runes.any(
      (rune) =>
          !(rune >= 65 && rune <= 90 ||
              rune >= 97 && rune <= 122 ||
              rune > 127 && _isLetter(rune) ||
              rune == 32 ||
              rune == 39 ||
              rune == 45),
    )) {
      errors['fullName'] =
          'El nombre completo solo puede contener letras, espacios, apóstrofo o guion.';
    }
    _validateEmailAndPassword(email, password, errors);
    return errors;
  }

  static Map<String, String> validateLogin({
    required String email,
    required String password,
  }) {
    final errors = <String, String>{};
    _validateEmailAndPassword(email, password, errors);
    return errors;
  }

  static bool _isLetter(int rune) {
    final char = String.fromCharCode(rune);
    return char.toLowerCase() != char.toUpperCase();
  }

  static void _validateEmailAndPassword(
    String email,
    String password,
    Map<String, String> errors,
  ) {
    final normalized = normalizeEmail(email);
    if (normalized.length > 120 || !_emailRe.hasMatch(normalized)) {
      errors['email'] = 'El correo electrónico no tiene un formato válido.';
    }
    if (password.length < 8 || password.length > 72) {
      errors['password'] = 'La contraseña debe tener entre 8 y 72 caracteres.';
    }
  }
}
