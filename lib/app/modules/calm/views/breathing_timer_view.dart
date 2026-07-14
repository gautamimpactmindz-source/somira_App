import 'dart:async';
import 'dart:math' show pi;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/animation/tab_breath_phase.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../../../shared/theme/app_tab_flow_theme.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/calm_flow_pop_scope.dart';
import '../../../shared/widgets/custom_top_app_bar.dart';
import '../../tabs/views/tabs_root_view.dart';
import '../controllers/breathing_timer_controller.dart';
import '../../../shared/theme/app_colors.dart';

class BreathingTimerView extends StatelessWidget {
  const BreathingTimerView({
    super.key,
    this.backgroundAsset,
    this.backgroundOverlayGradient,
    this.activeTab = AppBottomTab.discover,
    this.textColor,
    this.journeyId,
    this.isHomeGuidedJourney = false,
    this.sphereAsset,
  });

  final String? backgroundAsset;
  /// When non-null (e.g. Home guided journey), overrides [AppBottomTab.flowBreathingTimerOverlay].
  final LinearGradient? backgroundOverlayGradient;
  final AppBottomTab activeTab;
  final Color? textColor;

  /// When set (e.g. from Home Guided Journey), loads `getjourneyday/{journeyId}` for title + flow ids.
  final String? journeyId;

  /// True only when opened from Home → Get Started guided journey.
  final bool isHomeGuidedJourney;

  /// Overrides [AppBottomTab.flowBreathingSphereAsset] when non-null.
  final String? sphereAsset;

  @override
  Widget build(BuildContext context) {
    final screenBg = backgroundAsset ?? activeTab.flowScreenBackgroundAsset;
    final overlayGradient =
        backgroundOverlayGradient ?? activeTab.flowBreathingTimerOverlay;
    final contentColor = textColor ?? activeTab.flowPrimaryTextColor;
    final orbAsset = sphereAsset ?? activeTab.flowBreathingSphereAsset;

    // Not global: each route push must own a controller so Home can pass [journeyId]
    // without reusing a prior Calm-tab instance (global would ignore [init] on 2nd open).
    return GetBuilder<BreathingTimerController>(
      init: BreathingTimerController(
        journeyId: journeyId,
        isHomeGuidedJourney: isHomeGuidedJourney,
        activeTab: activeTab,
      ),
      global: false,
      builder: (controller) => CalmFlowPopScope(
        onExit: controller.stopAudioAndPopBack,
        child: Scaffold(
          body: AppBackground.custom(
          backgroundAsset: screenBg,
          overlayGradient: overlayGradient,
          child: SafeArea(
            top: false,
            left: false,
            right: false,
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final widthScale = constraints.maxWidth / 375.0;
                final heightScale = constraints.maxHeight / 812.0;
                final isCalmSphere = orbAsset == 'assets/images/sphereCalm.png';
                final orbW = isCalmSphere
                    ? 300 * widthScale
                    : 224.47 * widthScale * TabBreathPhase.layoutSizeBoost;
                final orbH = isCalmSphere
                    ? 300 * heightScale
                    : 241 * heightScale * TabBreathPhase.layoutSizeBoost;
                final orbGlowD = orbW < orbH ? orbW : orbH;

                return Stack(
                  children: [
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: CustomTopAppBar(
                        title: controller.sessionTitle,
                        onBackPressed: () {
                          unawaited(
                            CalmFlowPopScope.runExit(
                              controller.stopAudioAndPopBack,
                            ),
                          );
                        },
                        titleColor: activeTab == AppBottomTab.discover ? AppColors.textPrimary :  Colors.white,
                        titleShadows: const [ 
                          Shadow(
                            offset: Offset(0, 1),
                            blurRadius: 4,
                            color: Color(0x63000000),
                          ),
                        ],
                        backIconColor: activeTab.flowAppBarBackIconColor,
                      ),
                    ),
                    Positioned(
  top: 104 * heightScale,
  left: 20 * widthScale,
  right: 20 * widthScale,
  child: AnimatedOpacity(
    duration: const Duration(milliseconds: 600),
    curve: Curves.easeInOut,
    opacity: controller.isHomeGuidedJourney
        ? 1.0
        : activeTab == AppBottomTab.discover && controller.isPlaying
            ? 0.0
            : 1.0,
    child: controller.isHomeGuidedJourney
        ? _JourneyProgressBar(
            widthScale: widthScale,
            heightScale: heightScale,
            currentDay: controller.journeyCurrentDay,
            lastCompletedDay: controller.journeyLastCompletedDay,
            totalDays: controller.journeyTotalDays,
            sessionProgress: controller.currentDaySessionProgress,
            labelColor: activeTab == AppBottomTab.discover
                ? AppColors.textPrimary
                : activeTab.flowAppBarTitleColor,
          )
        : const SizedBox.shrink(),
  ),
),
                    Positioned(
                      top: 250 * heightScale,
                      left:
                          (constraints.maxWidth - orbW) / 2 -
                          (0.27 * widthScale),
                      child: SizedBox(
                        width: orbW,
                        height: orbH,
                        child: _BreathingTimerOrbGlow(
                          phase: controller.pulseController,
                          diameter: orbGlowD,
                          glowColor: const Color(0xFFC4B8F5),
                          child: Image.asset(orbAsset, fit: BoxFit.contain),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 100 * widthScale,
                      right: 90 * widthScale,
                      bottom: 200 * heightScale,
                      child: Row(
                        children: [
                          Expanded(
                            child: _BreathingTimerTextAction(
                              widthScale: widthScale,
                              heightScale: heightScale,
                              label: 'Restart',
                              icon: Icons.restart_alt_rounded,
                              color: contentColor,
                              onTap: controller.restartPulse,
                            ),
                          ),
                          SizedBox(width: 10 * widthScale),
                          Expanded(
                            child: _BreathingTimerTextAction(
                              widthScale: widthScale,
                              heightScale: heightScale,
                              label: 'Skip',
                              icon: Icons.skip_next_rounded,
                              color: contentColor,
                              onTap: controller.skipSession,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 0 * widthScale,
                      right: 0 * widthScale,
                      bottom: 0 * heightScale,
                      child: AppBottomNavBar(
                        activeTab: activeTab,
                        onTabSelected: (tab) async {
                          await controller.stopEverythingForExit();
                          switch (tab) {
                            case AppBottomTab.discover:
                              Get.off(
                                () => const TabsRootView(
                                  initialTab: AppBottomTab.discover,
                                ),
                              );
                              break;
                            case AppBottomTab.calm:
                              Get.off(
                                () => const TabsRootView(
                                  initialTab: AppBottomTab.calm,
                                ),
                              );
                              break;
                            case AppBottomTab.sleep:
                              Get.off(
                                () => const TabsRootView(
                                  initialTab: AppBottomTab.sleep,
                                ),
                              );
                              break;
                            case AppBottomTab.morning:
                              Get.off(
                                () => const TabsRootView(
                                  initialTab: AppBottomTab.morning,
                                ),
                              );
                              break;
                            case AppBottomTab.profile:
                              Get.off(
                                () => const TabsRootView(
                                  initialTab: AppBottomTab.profile,
                                ),
                              );
                              break;
                          }
                        },
                        widthScale: widthScale,
                        heightScale: heightScale,
                        backgroundAsset: activeTab.flowDetailNavBarAsset,
                        backgroundColor: null,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        ),
      ),
    );
  }
}

class ResetTimerView extends BreathingTimerView {
  const ResetTimerView({super.key});
}

class _JourneyProgressBar extends StatelessWidget {
  const _JourneyProgressBar({
    required this.widthScale,
    required this.heightScale,
    required this.currentDay,
    required this.lastCompletedDay,
    required this.totalDays,
    required this.sessionProgress,
    required this.labelColor,
  });

  final double widthScale;
  final double heightScale;
  final int currentDay;
  final int lastCompletedDay;
  final int totalDays;
  final double sessionProgress;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    final safeTotalDays = totalDays.clamp(1, 7);
    final safeCurrentDay = currentDay.clamp(1, safeTotalDays);
    final safeLastCompletedDay = lastCompletedDay.clamp(0, safeTotalDays);
    final completedThrough = safeLastCompletedDay;
    final ringColor = labelColor.withValues(alpha: 0.82);
    final inactiveRing = labelColor.withValues(alpha: 0.20);
    final solidColor = labelColor.withValues(alpha: 0.88);
    final circleSize = 33 * widthScale;
    const strokeWidth = 5.0;

    return Column(
      children: [
        SizedBox(height: 50 * heightScale),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(safeTotalDays, (index) {
            final dayNumber = index + 1;
            final isCompleted = dayNumber <= completedThrough;
            final isCurrent =
                dayNumber == safeCurrentDay && !isCompleted;

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Night $dayNumber',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 9 * widthScale,
                    fontWeight: FontWeight.w600,
                    color: labelColor.withValues(alpha: 0.82),
                  ),
                ),
                SizedBox(height: 7 * widthScale),
                _JourneyDayIndicator(
                  size: circleSize,
                  strokeWidth: strokeWidth,
                  ringColor: ringColor,
                  inactiveRing: inactiveRing,
                  solidColor: solidColor,
                  isCompleted: isCompleted,
                  isCurrent: isCurrent,
                  progress: isCurrent ? sessionProgress : 0,
                ),
              ],
            );
          }),
        ),
      ],
    );
  }
}

class _JourneyDayIndicator extends StatelessWidget {
  const _JourneyDayIndicator({
    required this.size,
    required this.strokeWidth,
    required this.ringColor,
    required this.inactiveRing,
    required this.solidColor,
    required this.isCompleted,
    required this.isCurrent,
    required this.progress,
  });

  final double size;
  final double strokeWidth;
  final Color ringColor;
  final Color inactiveRing;
  final Color solidColor;
  final bool isCompleted;
  final bool isCurrent;
  final double progress;

  @override
  Widget build(BuildContext context) {
    if (isCompleted) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: solidColor,
        ),
      );
    }

    if (isCurrent) {
      return SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingProgressPainter(
            progress: progress.clamp(0.0, 1.0),
            strokeWidth: strokeWidth,
            trackColor: inactiveRing,
            progressColor: ringColor,
          ),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.35),
        border: Border.all(color: inactiveRing, width: strokeWidth),
      ),
    );
  }
}

class _RingProgressPainter extends CustomPainter {
  _RingProgressPainter({
    required this.progress,
    required this.strokeWidth,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final double strokeWidth;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -pi / 2,
        2 * pi * progress,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}

/// Screen-local glow/scale to avoid perceived hitch near inhale→exhale switch.
/// Keeps 4s inhale / 6s exhale with continuous easing and no hold plateau.
class _BreathingTimerOrbGlow extends StatelessWidget {
  const _BreathingTimerOrbGlow({
    required this.phase,
    required this.diameter,
    required this.glowColor,
    required this.child,
  });

  final Animation<double> phase;
  final double diameter;
  final Color glowColor;
  final Widget child;

  static const _inhaleRatio = 0.4; // 4s of 10s

  double _smoothScale(double t) {
    final x = t % 1.0;
    if (x < _inhaleRatio) {
      final u = Curves.easeInOutCubic.transform(x / _inhaleRatio);
      return 1.0 + (1.06 - 1.0) * u;
    }
    final u = Curves.easeInOutCubic.transform(
      (x - _inhaleRatio) / (1 - _inhaleRatio),
    );
    return 1.0 + (1.06 - 1.0) * (1 - u);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: phase,
      builder: (context, child) {
        final s = _smoothScale(phase.value);
        final p = ((s - 1.0) / 0.06).clamp(0.0, 1.0);
        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            for (var i = 0; i < 3; i++) _glowLayer(i.toDouble(), p),
            Transform.scale(scale: s, child: child!),
          ],
        );
      },
      child: child,
    );
  }

  Widget _glowLayer(double i, double p) {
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

/// Text + suffix icon; underline on label only. Text shadow matches
/// `box-shadow: 0px 1px 2px 0px #00000045`.
class _BreathingTimerTextAction extends StatelessWidget {
  const _BreathingTimerTextAction({
    required this.widthScale,
    required this.heightScale,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final double widthScale;
  final double heightScale;
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  static const _textShadow = Color(0x45000000);

  @override
  Widget build(BuildContext context) {
    final textStyle = TextStyle(
      fontFamily: 'Inter',
      fontSize: 16 * widthScale,
      fontWeight: FontWeight.w600,
      height: 1.0,
      letterSpacing: 0,
      color: color,
      decoration: TextDecoration.underline,
      decorationColor: color,
      shadows: const [
        Shadow(offset: Offset(0, 1), blurRadius: 2, color: _textShadow),
      ],
    );

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 12 * heightScale),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, textAlign: TextAlign.center, style: textStyle),
              SizedBox(width: 6 * widthScale),
              Icon(
                icon,
                size: 20 * widthScale,
                color: color,
                shadows: const [
                  Shadow(
                    offset: Offset(0, 1),
                    blurRadius: 2,
                    color: _textShadow,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
