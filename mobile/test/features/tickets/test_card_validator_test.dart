import 'package:flutter_test/flutter_test.dart';
import 'package:stampgo/features/tickets/domain/test_card.dart';

void main() {
  group('TestCardValidator', () {
    test('documented test profiles pass', () {
      for (final number in TestCardValidator.catalogNumbers) {
        final errors = TestCardValidator.validate(
          cardNumber: number,
          holder: 'Ana Uno',
          expiry: '12/28',
          cvv: '123',
        );
        expect(errors, isEmpty, reason: number);
      }
    });

    test('real-looking numbers outside the catalog are refused (RN-17)', () {
      final errors = TestCardValidator.validate(
        cardNumber: '4242 4242 4242 4242',
        holder: 'Ana Uno',
        expiry: '12/28',
        cvv: '123',
      );
      expect(
        errors['testCardNumber'],
        contains('perfiles de tarjeta de prueba'),
      );
    });

    test('expiry, cvv and holder rules mirror the server', () {
      final errors = TestCardValidator.validate(
        cardNumber: '4111111111111111',
        holder: ' ',
        expiry: '13/99',
        cvv: '12',
      );
      expect(
        errors.keys,
        containsAll(['testCardHolder', 'testExpiry', 'testCvv']),
      );
    });

    test('fee previews use the exact integer rule (RN-16)', () {
      expect(TestCardValidator.feeFor(2500), 200);
      expect(TestCardValidator.feeFor(63), 5);
      expect(TestCardValidator.feeFor(50), 4);
    });
  });
}
