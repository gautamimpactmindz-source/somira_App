import 'package:flutter/services.dart';

/// Printable ASCII only (space through tilde).
final List<TextInputFormatter> asciiPasswordInputFormatters = [
  FilteringTextInputFormatter.allow(RegExp(r'[\x20-\x7E]')),
];
