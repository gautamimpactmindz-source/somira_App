import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../animation/tab_breath_phase.dart';

/// Three soft blurred discs behind [child]; expand / brighten with inhale.
class BreathingOrbGlowStack extends StatelessWidget {
  const BreathingOrbGlowStack({
    super.key,
    required this.phaseT,
    required this.diameter,
    required this.glowColor,
    required this.child,
  });

  /// 0→1 over [TabBreathPhase.cycleDuration].
  final double phaseT;
  final double diameter;
  final Color glowColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scale = TabBreathPhase.scale(phaseT);
    final p = TabBreathPhase.glowProgress(phaseT);

    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        for (var i = 0; i < 3; i++) _glowLayer(i, p),
        Transform.scale(scale: scale, child: child),
      ],
    );
  }

  Widget _glowLayer(int index, double p) {
    final i = index.toDouble();
    final baseScale = 1.04 + i * 0.055;
    final breathScale = (0.018 + i * 0.012) * p;
    final s = baseScale + breathScale;

    final baseOpacity = 0.038 + i * 0.022;
    final breathOpacity = (0.04 + i * 0.024) * p;
    final o = (baseOpacity + breathOpacity).clamp(0.0, 0.22);

    final blur = 9.0 + i * 8.0 + p * 5.5;

    return IgnorePointer(
      child: Transform.scale(
        scale: s,
        child: Opacity(
          opacity: o,
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            child: Container(
              width: diameter,
              height: diameter,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: glowColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Drives [BreathingOrbGlowStack] from a forward-repeating breath controller.
class BreathingOrbAnimatedGlow extends StatelessWidget {
  const BreathingOrbAnimatedGlow({
    super.key,
    required this.animation,
    required this.diameter,
    required this.glowColor,
    required this.child,
  });

  final Animation<double> animation;
  final double diameter;
  final Color glowColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return BreathingOrbGlowStack(
          phaseT: animation.value,
          diameter: diameter,
          glowColor: glowColor,
          child: child!,
        );
      },
      child: child,
    );
  }
}
