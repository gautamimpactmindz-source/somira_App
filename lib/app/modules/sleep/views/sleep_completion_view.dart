import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/animation/tab_breath_phase.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../../../shared/widgets/night_sphere_breathing_orb.dart';
import '../../tabs/views/tabs_root_view.dart';
import '../../../app.dart';

class SleepCompletionView extends StatelessWidget {
  const SleepCompletionView({
    super.key,
    this.showBottomChrome = true,
  });

  /// When false, omits the bottom nav bar (used inside [TabsRootView]).
  final bool showBottomChrome;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final widthScale = constraints.maxWidth / 375.0;
        final heightScale = constraints.maxHeight / 812.0;
        final nightSphereSide =
            400 * widthScale * TabBreathPhase.layoutSizeBoost;

        return Scaffold(
          body: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/images/nightbck.png',
                  fit: BoxFit.cover,
                ),
              ),
              SafeArea(
                top: false,
                left: false,
                right: false,
                bottom: false,
                child: Stack(
                  children: [
                    Center(
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: 24 * widthScale,
                          right: 24 * widthScale,
                          bottom: 130 * heightScale,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(height: 80 * heightScale),
                            Text(
                              'Your sleep rhythm\nis returning',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 27 * widthScale,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            Align(
                              alignment: Alignment.topCenter,
                              heightFactor: 0.9,
                              child: NightSphereBreathingOrb(
                                diameter: nightSphereSide,
                                rotationRadians: -15 * (math.pi / 180),
                              ),
                            ),
                            Text(
                              'You’ve completed your first 7 nights',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 16 * widthScale,
                                fontWeight: FontWeight.w500,
                                color: Colors.white.withValues(alpha: 0.95),
                              ),
                            ),
                            SizedBox(height: 16 * heightScale),
                            _ContinueButton(
                              widthScale: widthScale,
                              heightScale: heightScale,
                              onTap: () =>
                                  Get.toNamed(AppRoutes.sleepSpaceSelection),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (showBottomChrome) ...[
                      Positioned(
                        left: 0 * widthScale,
                        right: 0 * widthScale,
                        bottom: 0 * heightScale,
                        child: AppBottomNavBar(
                          activeTab: AppBottomTab.sleep,
                          onTabSelected: (tab) {
                            Get.off(() => TabsRootView(initialTab: tab));
                          },
                          widthScale: widthScale,
                          heightScale: heightScale,
                          backgroundAsset: 'assets/images/nightTabBck.png',
                          backgroundColor: null,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ContinueButton extends StatelessWidget {
  const _ContinueButton({
    required this.widthScale,
    required this.heightScale,
    required this.onTap,
  });

  final double widthScale;
  final double heightScale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = 22 * widthScale;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox(
          width: 220 * widthScale,
          height: 55 * heightScale,
          child: Stack(
            alignment: const Alignment(0, -0.2),
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/images/whiteButton.png',
                  fit: BoxFit.fill,
                ),
              ),
              Text(
                'Continue',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14 * widthScale,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF2B245E),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

