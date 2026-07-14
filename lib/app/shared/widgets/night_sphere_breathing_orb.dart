import 'package:flutter/material.dart';

import '../animation/tab_breath_phase.dart';

/// Same gentle breath cycle as the main Night tab orb ([SleepView]).
class NightSphereBreathingOrb extends StatefulWidget {
  const NightSphereBreathingOrb({
    super.key,
    required this.diameter,
    this.rotationRadians = 0,
  });

  final double diameter;
  final double rotationRadians;

  @override
  State<NightSphereBreathingOrb> createState() =>
      _NightSphereBreathingOrbState();
}

class _NightSphereBreathingOrbState extends State<NightSphereBreathingOrb>
    with SingleTickerProviderStateMixin {
  static const _nightSphereScale = 0.9;
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: TabBreathPhase.cycleDuration,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget orb = AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final scale = TabBreathPhase.scale(_controller.value);
        return Transform.scale(
          scale: scale,
          child: child,
        );
      },
      child: SizedBox(
        width: widget.diameter * _nightSphereScale,
        height: widget.diameter * _nightSphereScale,
        child: Image.asset(
          'assets/images/nightSphere.png',
          fit: BoxFit.contain,
        ),
      ),
    );
    if (widget.rotationRadians != 0) {
      orb = Transform.rotate(
        angle: widget.rotationRadians,
        child: orb,
      );
    }
    return orb;
  }
}
