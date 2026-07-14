import 'package:flutter/material.dart';

/// Gentle orb pulse: ~6% expansion, 4s inhale / 6s exhale, micro-settles at
/// peaks so motion eases to rest without a felt inhale/exhale switch.
/// [t] is 0→1 over one full cycle (use with [AnimationController.repeat], not reverse).
class TabBreathPhase {
  TabBreathPhase._();

  static const int inhaleMs = 4000;
  static const int exhaleMs = 6000;

  /// Subtle plateau at top/bottom (~0.2s) — slows motion without a visible hold.
  static const int settleMs = 200;

  static const int _totalMs = inhaleMs + settleMs + exhaleMs + settleMs;

  static const Duration cycleDuration = Duration(milliseconds: _totalMs);

  static const double scaleAtRest = 1.0;

  /// ~6% max growth — gentle pulse, not a “breathing balloon”.
  static const double scaleAtPeak = 1.06;

  /// ~17.5% larger base orb vs previous layout constants (layout only; unchanged).
  static const double layoutSizeBoost = 1.175;

  static final double _rInhaleEnd = inhaleMs / _totalMs;
  static final double _rSettleTopEnd = (inhaleMs + settleMs) / _totalMs;
  static final double _rExhaleEnd = (inhaleMs + settleMs + exhaleMs) / _totalMs;

  /// Smooth ease with natural slowdown at extrema (not linear).
  static final Curve _pulseEase = Curves.easeInOutCubic;

  static double _norm(double t) {
    var x = t % 1.0;
    if (x < 0) x += 1.0;
    return x;
  }

  static double scale(double t) {
    final x = _norm(t);
    final amp = scaleAtPeak - scaleAtRest;

    if (x < _rInhaleEnd) {
      final u = x / _rInhaleEnd;
      final e = _pulseEase.transform(u);
      return scaleAtRest + amp * e;
    }
    if (x < _rSettleTopEnd) {
      return scaleAtPeak;
    }
    if (x < _rExhaleEnd) {
      final u = (x - _rSettleTopEnd) / (_rExhaleEnd - _rSettleTopEnd);
      final e = _pulseEase.transform(u);
      return scaleAtRest + amp * (1.0 - e);
    }
    return scaleAtRest;
  }

  /// Drives glow intensity; matches perceived expansion amount.
  static double glowProgress(double t) {
    final s = scale(t);
    return ((s - scaleAtRest) / (scaleAtPeak - scaleAtRest)).clamp(0.0, 1.0);
  }
}
