import 'package:flutter/services.dart';

/// Converts Persian/Arabic digits to English digits and strips non-digits.
String _digitsOnly(String input) {
  const persian = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  const arabic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  String res = input;
  for (int i = 0; i < 10; i++) {
    res = res.replaceAll(persian[i], i.toString());
    res = res.replaceAll(arabic[i], i.toString());
  }
  return res.replaceAll(RegExp(r'[^0-9]'), '');
}

/// Formats a numeric string with commas every 3 digits (e.g. "2800000" -> "2,800,000").
String formatWithCommas(String rawDigits) {
  if (rawDigits.isEmpty) return '';
  final clean = rawDigits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  final buffer = StringBuffer();
  int len = clean.length;
  for (int i = 0; i < len; i++) {
    buffer.write(clean[i]);
    int remaining = len - i - 1;
    if (remaining > 0 && remaining % 3 == 0) {
      buffer.write(',');
    }
  }
  return buffer.toString();
}

/// Formats an integer amount for TextEditingController initialization.
String formatCurrencyInput(int value) {
  if (value <= 0) return '';
  return formatWithCommas(value.toString());
}

/// Parses a formatted currency string (with commas or Persian digits) into int.
int parseCurrency(String text, {int fallback = 0}) {
  final digits = _digitsOnly(text);
  if (digits.isEmpty) return fallback;
  return int.tryParse(digits) ?? fallback;
}

/// Live TextInputFormatter that separates numbers in groups of 3 with commas.
class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = _digitsOnly(newValue.text);
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final formatted = formatWithCommas(digits);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
