import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  static const Color textPrimary = Color(0xFF7C5FAE);
  static const Color textDark = Color(0xFF41388C);

  // Subscription screen palette (from design spec).
  static const Color subscriptionTextPrimary = Color(0xFF7C5FAE);
  static const Color subscriptionAccent = Color(0xFF8164E2);
  static const Color subscriptionBestValueBg = Color(0xFF4C3DAA);

  /// Onboarding flow horizontal divider: 90deg, #CFBBFE → #7C5FAE → #CEB9FE.
  static const LinearGradient onboardingDividerGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFFCFBBFE),
      Color(0xFF7C5FAE),
      Color(0xFFCEB9FE),
    ],
    stops: [0.0, 0.5, 1.0],
  );

  /// Night onboarding divider: 90deg, #7049D3 → #AD98D3 → #7F74E2.
  static const LinearGradient onboardingDividerGradientNight = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFF7049D3),
      Color(0xFFAD98D3),
      Color(0xFF7F74E2),
    ],
    stops: [0.0, 0.5, 1.0],
  );
}

