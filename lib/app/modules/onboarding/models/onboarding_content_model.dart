import 'package:flutter/material.dart';

class OnboardingContentModel {
  const OnboardingContentModel({
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.backgroundGradient,
    required this.buttonGradient,
  });

  final String title;
  final String subtitle;
  final String buttonText;
  final List<Color> backgroundGradient;
  final List<Color> buttonGradient;
}
