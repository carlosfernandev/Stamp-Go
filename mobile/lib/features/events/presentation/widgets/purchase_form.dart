import 'package:flutter/material.dart';

import '../../../../core/theme/stampgo_tokens.dart';

/// Simulated-payment warning + test-card fields for S04 (RF-011/RN-17).
/// The warning is permanent and prominent: no real cards, ever.
class PurchaseForm extends StatelessWidget {
  const PurchaseForm({
    super.key,
    required this.cardNumber,
    required this.holder,
    required this.expiry,
    required this.cvv,
    required this.fieldErrors,
  });

  final TextEditingController cardNumber;
  final TextEditingController holder;
  final TextEditingController expiry;
  final TextEditingController cvv;
  final Map<String, String> fieldErrors;

  InputDecoration _decoration(String label, String? field) =>
      InputDecoration(labelText: label, errorText: fieldErrors[field]);

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(StampGoMetrics.pagePadding),
          decoration: BoxDecoration(
            color: tokens.surfaceCard,
            border: Border.all(color: tokens.borderControl),
            borderRadius: BorderRadius.circular(StampGoMetrics.cardRadius),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.warning_amber_rounded, color: tokens.inkPrimary),
              const SizedBox(width: StampGoMetrics.minActionGap),
              Expanded(
                child: Text(
                  'Entorno de pago simulado — No ingresar tarjetas reales',
                  style: TextStyle(
                    color: tokens.inkPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          key: const Key('testCardNumberField'),
          controller: cardNumber,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          decoration: _decoration(
            'Número de tarjeta de prueba',
            'testCardNumber',
          ).copyWith(hintText: '4111 1111 1111 1111'),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('testCardHolderField'),
          controller: holder,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: _decoration('Titular de prueba', 'testCardHolder'),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                key: const Key('testExpiryField'),
                controller: expiry,
                keyboardType: TextInputType.datetime,
                textInputAction: TextInputAction.next,
                decoration: _decoration('Vencimiento MM/AA', 'testExpiry'),
              ),
            ),
            const SizedBox(width: StampGoMetrics.pagePadding),
            Expanded(
              child: TextField(
                key: const Key('testCvvField'),
                controller: cvv,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: _decoration('CVV de prueba', 'testCvv'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
