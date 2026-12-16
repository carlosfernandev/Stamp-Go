/// Deterministic test-card profiles (SAD/03 §3.4, RN-17) and the
/// preventive client validation mirroring the server contract.
/// Real or invented numbers outside this catalog are refused locally
/// with a per-field error and never reach the server.
class TestCardValidator {
  const TestCardValidator._();

  static const Set<String> catalogNumbers = {
    '4111111111111111',
    '5555555555554444',
    '4000000000000002',
    '4000000000000069',
  };

  static final RegExp _expiryRe = RegExp(r'^(0[1-9]|1[0-2])/\d{2}$');
  static final RegExp _cvvRe = RegExp(r'^\d{3,4}$');

  /// `fee = (base * 8 + 50) ~/ 100`, `total = base + fee` — the exact
  /// integer rule the server applies (RN-16); this client never
  /// redefines it, it only previews the same arithmetic.
  static int feeFor(int basePriceCents) => (basePriceCents * 8 + 50) ~/ 100;

  static Map<String, String> validate({
    required String cardNumber,
    required String holder,
    required String expiry,
    required String cvv,
  }) {
    final errors = <String, String>{};
    final number = cardNumber.replaceAll(' ', '').replaceAll('-', '').trim();
    if (!RegExp(r'^\d{16}$').hasMatch(number)) {
      errors['testCardNumber'] =
          'El número de tarjeta de prueba debe tener 16 dígitos.';
    } else if (!catalogNumbers.contains(number)) {
      errors['testCardNumber'] =
          'Solo se aceptan los perfiles de tarjeta de prueba documentados.';
    }
    final normalizedHolder = holder.trim().split(RegExp(r'\s+')).join(' ');
    if (normalizedHolder.isEmpty || normalizedHolder.length > 80) {
      errors['testCardHolder'] = 'Ingresa el titular de la tarjeta de prueba.';
    }
    if (!_expiryRe.hasMatch(expiry.trim())) {
      errors['testExpiry'] = 'El vencimiento debe tener formato MM/AA válido.';
    }
    if (!_cvvRe.hasMatch(cvv.trim())) {
      errors['testCvv'] = 'El código debe tener 3 o 4 dígitos.';
    }
    return errors;
  }
}
