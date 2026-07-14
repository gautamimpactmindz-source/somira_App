import 'package:flutter/material.dart';

import 'app_background.dart';
import 'onboarding_background.dart';

@Deprecated('Use OnboardingBackground instead.')
class CommonBackground extends StatelessWidget {
  const CommonBackground({
    super.key,
    required this.child,
    this.backgroundAsset = 'assets/images/bck.webp',
    this.backgroundFit = BoxFit.cover,
    this.overlayGradient,
  });

  final Widget child;
  final String backgroundAsset;
  final BoxFit backgroundFit;
  final LinearGradient? overlayGradient;

  @override
  Widget build(BuildContext context) {
    return AppBackground.custom(
      backgroundAsset: backgroundAsset,
      backgroundFit: backgroundFit,
      overlayGradient: overlayGradient,
      child: child,
    );
  }
}

