import 'package:flutter_test/flutter_test.dart';
import 'package:stampgo/features/auth/domain/auth_validator.dart';

void main() {
  group('AuthValidator (mirror of the server contract)', () {
    test('valid registration passes after normalization', () {
      final errors = AuthValidator.validateRegistration(
        fullName: '  Ana   María  Uno ',
        email: '  ANA@Example.ORG ',
        password: 'stampgo123',
      );
      expect(errors, isEmpty);
      expect(
        AuthValidator.normalizeFullName('  Ana   María  Uno '),
        'Ana María Uno',
      );
      expect(
        AuthValidator.normalizeEmail('  ANA@Example.ORG '),
        'ana@example.org',
      );
    });

    test('fullName rules: 2..80, letters/spaces/apostrophe/hyphen only', () {
      String? nameError(String name) => AuthValidator.validateRegistration(
        fullName: name,
        email: 'ana@example.org',
        password: 'stampgo123',
      )['fullName'];

      expect(nameError('A'), isNotNull);
      expect(nameError('Ana123'), isNotNull);
      expect(nameError('Ana ${'Uno ' * 30}'), isNotNull);
      expect(nameError("María-José O'Neil"), isNull);
    });

    test('email and password rules match the server catalog', () {
      final errors = AuthValidator.validateLogin(
        email: 'no-es-un-correo',
        password: 'short',
      );
      expect(errors.keys, containsAll(['email', 'password']));

      final tooLongEmail = '${'a' * 110}@example.org';
      expect(
        AuthValidator.validateLogin(
          email: tooLongEmail,
          password: 'stampgo123',
        )['email'],
        isNotNull,
      );
      expect(
        AuthValidator.validateLogin(
          email: 'ana@example.org',
          password: 'x' * 73,
        )['password'],
        isNotNull,
      );
    });
  });
}
