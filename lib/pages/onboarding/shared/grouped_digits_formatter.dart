import 'package:flutter/services.dart';

/// Keeps only digits (up to [maxDigits]) and shows them in groups of
/// [groupSize] separated by a space: `776836170` → `776 836 170`.
class GroupedDigitsFormatter extends TextInputFormatter {
  final int maxDigits;
  final int groupSize;

  const GroupedDigitsFormatter({required this.maxDigits, this.groupSize = 3});

  static final _nonDigits = RegExp(r'\D');

  static String digitsOnly(String text) => text.replaceAll(_nonDigits, '');

  static String group(String digits, {int groupSize = 3}) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % groupSize == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = digitsOnly(newValue.text);
    if (digits.length > maxDigits) digits = digits.substring(0, maxDigits);

    final cursor = newValue.selection.isValid
        ? newValue.selection.end.clamp(0, newValue.text.length)
        : newValue.text.length;
    final digitsBeforeCursor = digitsOnly(
      newValue.text.substring(0, cursor),
    ).length.clamp(0, digits.length);

    final text = group(digits, groupSize: groupSize);
    final offset = digitsBeforeCursor == 0
        ? 0
        : digitsBeforeCursor + (digitsBeforeCursor - 1) ~/ groupSize;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
