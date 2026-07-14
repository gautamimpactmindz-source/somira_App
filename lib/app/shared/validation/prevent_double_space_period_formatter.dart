import 'package:flutter/services.dart';

/// Blocks the mobile keyboard shortcut that inserts ". " after two spaces.
class PreventDoubleSpacePeriodFormatter extends TextInputFormatter {
  const PreventDoubleSpacePeriodFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final oldText = oldValue.text;
    final newText = newValue.text;

    if (oldText.endsWith(' ') &&
        newText.endsWith('. ') &&
        newText.length == oldText.length + 1 &&
        newText.startsWith(oldText.substring(0, oldText.length - 1))) {
      final text = '$oldText ';
      return TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }

    if (oldText.endsWith(' ') &&
        newText.endsWith('.') &&
        newText.length == oldText.length &&
        newText.substring(0, newText.length - 1) ==
            oldText.substring(0, oldText.length - 1)) {
      final text = '$oldText ';
      return TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }

    return newValue;
  }
}
