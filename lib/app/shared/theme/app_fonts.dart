import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class AppFonts {
  static String? get platformFamily =>
      defaultTargetPlatform == TargetPlatform.android ? 'Inter' : null;
}
