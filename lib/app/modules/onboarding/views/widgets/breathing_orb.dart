import 'package:flutter/material.dart';

import '../../../../shared/animation/tab_breath_phase.dart';
import '../../../../shared/widgets/breathing_orb_glow_stack.dart';

enum BreathingOrbVariant { day, night }

/// Use as [AnimationController.duration] with `repeat()` (not `repeat(reverse: true)`)
/// when driving [BreathingOrb].
const kBreathingOrbCycleDuration = TabBreathPhase.cycleDuration;

class BreathingOrb extends StatelessWidget {
  const BreathingOrb({
    super.key,
    required this.controller,
    required this.layoutScale,
    this.width,
    this.height,
    this.assetPath,
    this.variant = BreathingOrbVariant.day,
  });

  final Animation<double> controller;
  final double layoutScale;
  final double? width;
  final double? height;
  final String? assetPath;
  final BreathingOrbVariant variant;

  static const _baseOrbPx = 162.0 * TabBreathPhase.layoutSizeBoost;
  static const _nightSphereScale = 0.9;

  Color get _glowColor => variant == BreathingOrbVariant.night
      ? const Color(0xFF9EB6FF)
      : const Color(0xFFC4B8F5);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        if (variant == BreathingOrbVariant.night) {
          return _buildNight();
        }
        return _buildDay();
      },
    );
  }

  Widget _buildNight() {
    final path = assetPath ?? 'assets/images/nightSphere.png';
    final image = Image.asset(path, fit: BoxFit.contain);
    final sized = (width != null && height != null)
        ? SizedBox(
            width: width! * _nightSphereScale,
            height: height! * _nightSphereScale,
            child: image,
          )
        : SizedBox.expand(child: image);
    return Transform.scale(
      scale: TabBreathPhase.scale(controller.value),
      child: sized,
    );
  }

  Widget _buildDay() {
    final orbW = width ?? (_baseOrbPx * layoutScale);
    final orbH = height ?? (_baseOrbPx * layoutScale);
    final path = assetPath ?? 'assets/images/onbSphere.png';
    final d = orbW < orbH ? orbW : orbH;

    return BreathingOrbGlowStack(
      phaseT: controller.value,
      diameter: d,
      glowColor: _glowColor,
      child: SizedBox(
        width: orbW,
        height: orbH,
        child: ClipOval(
          child: Image.asset(
            path,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
          ),
        ),
      ),
    );
  }
}
