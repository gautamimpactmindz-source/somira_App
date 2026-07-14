import 'dart:math' as math;

import 'package:flutter/material.dart';

class AppBackground extends StatelessWidget {
  const AppBackground.custom({
    super.key,
    required this.child,
    required this.backgroundAsset,
    this.backgroundFit = BoxFit.cover,
    this.overlayGradient,
    this.showFilmGrain = true,
  });

  const AppBackground.onboarding({
    Key? key,
    required Widget child,
    BoxFit backgroundFit = BoxFit.cover,
    LinearGradient? overlayGradient,
    bool showFilmGrain = true,
  }) : this.custom(
         key: key,
         child: child,
         backgroundAsset: 'assets/images/homeBCK.png',
         backgroundFit: backgroundFit,
         overlayGradient: overlayGradient,
         showFilmGrain: showFilmGrain,
       );

  const AppBackground.defaultBackground({
    Key? key,
    required Widget child,
    BoxFit backgroundFit = BoxFit.cover,
    LinearGradient? overlayGradient,
    bool showFilmGrain = true,
  }) : this.custom(
         key: key,
         child: child,
         backgroundAsset: 'assets/images/bck.webp',
         backgroundFit: backgroundFit,
         overlayGradient: overlayGradient,
         showFilmGrain: showFilmGrain,
       );

  const AppBackground.calm({
    Key? key,
    required Widget child,
    BoxFit backgroundFit = BoxFit.cover,
    LinearGradient? overlayGradient,
    bool showFilmGrain = true,
  }) : this.custom(
         key: key,
         child: child,
         backgroundAsset: 'assets/images/calmBck.png',
         backgroundFit: backgroundFit,
         overlayGradient: overlayGradient,
         showFilmGrain: showFilmGrain,
       );

  final Widget child;
  final String backgroundAsset;
  final BoxFit backgroundFit;
  final LinearGradient? overlayGradient;
  final bool showFilmGrain;

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              backgroundAsset,
              fit: backgroundFit,
            ),
          ),
          if (overlayGradient != null)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: overlayGradient,
                ),
              ),
            ),
          if (showFilmGrain)
            Positioned.fill(
              child: ClipRect(
                child: CustomPaint(
                  painter: const _FilmGrainPainter(),
                  isComplex: true,
                  willChange: false,
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

/// Very light speckle over the cloud / gradient stack (Apple-style material
/// doesn’t read “plastic” on perfectly smooth fills).
class _FilmGrainPainter extends CustomPainter {
  const _FilmGrainPainter();

  double _hash(double x, double y) {
    final a = math.sin(x * 12.9898 + y * 78.233) * 43758.5453;
    return a - a.floorToDouble();
  }

  @override
  void paint(Canvas canvas, Size size) {
    const step = 3.2;
    for (var y = 0.0; y < size.height; y += step) {
      for (var x = 0.0; x < size.width; x += step) {
        final v = _hash(x * 0.07, y * 0.07);
        if (v < 0.4) continue;
        final a = 0.012 + (v - 0.4) * 0.045;
        final light = v > 0.72;
        canvas.drawCircle(
          Offset(x, y),
          0.55,
          Paint()
            ..color = (light ? Colors.white : Colors.black)
                .withValues(alpha: light ? a : a * 0.65),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
