import 'package:flutter/material.dart';

import '../../../../core/theme/stampgo_tokens.dart';

/// `YYYY-MM-DD HH:mm` with zero-padded parts (picker field display).
String formatEventDateTime(DateTime value) {
  String two(int part) => part.toString().padLeft(2, '0');
  return '${value.year}-${two(value.month)}-${two(value.day)} '
      '${two(value.hour)}:${two(value.minute)}';
}

/// Parses a dollar amount typed by the user into integer cents without
/// binary floating point (`25`, `25.5`, `25.50` → 2500). Returns null
/// when the text is not a plain non-negative decimal with ≤2 decimals.
int? parsePriceToCents(String raw) {
  final text = raw.trim().replaceAll('\$', '').replaceAll(',', '');
  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(text);
  if (match == null) return null;
  final dollars = int.parse(match.group(1)!);
  final cents = int.parse((match.group(2) ?? '0').padRight(2, '0'));
  return dollars * 100 + cents;
}

/// Minimum-48dp date+time picker field opening the platform pickers.
class DateTimePickerField extends StatelessWidget {
  const DateTimePickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.errorText,
  });

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final String? errorText;

  Future<void> _pick(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: value,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: value.add(const Duration(days: 3650)),
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(value),
    );
    if (time == null) return;
    onChanged(
      DateTime(date.year, date.month, date.day, time.hour, time.minute),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: tokens.inkSecondary)),
        const SizedBox(height: 4),
        OutlinedButton.icon(
          onPressed: () => _pick(context),
          icon: const Icon(Icons.schedule),
          label: Text(formatEventDateTime(value)),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(StampGoMetrics.minTouchTarget, 48),
            alignment: Alignment.centerLeft,
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Text(
            errorText!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
      ],
    );
  }
}
