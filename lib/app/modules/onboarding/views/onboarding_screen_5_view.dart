import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/animation/tab_breath_phase.dart';
import '../../../shared/widgets/app_background.dart';
import '../controllers/onboarding_controller.dart';
import '../models/onboarding_need.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_fonts.dart';
import 'widgets/breathing_orb.dart';

class OnboardingScreen5View extends StatelessWidget {
  const OnboardingScreen5View({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OnboardingController>();

    return Scaffold(
      body: Obx(() {
        final isNight =
            controller.currentVisualTheme == OnboardingVisualTheme.night;
        final textColor = isNight
            ? const Color(0xFFD9C6F0)
            : AppColors.textDark;
        final backgroundAsset = isNight
            ? 'assets/images/nightbck.png'
            : 'assets/images/homeBCK.png';
        final sphereAsset = isNight
            ? 'assets/images/nightSphere.png'
            : 'assets/images/onbSphere.png';

        return AppBackground.custom(
          backgroundAsset: backgroundAsset,
          overlayGradient: isNight
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x22000000), Color(0x44000000)],
                )
              : null,
          child: SafeArea(
            top: false,
            left: false,
            right: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final widthScale = constraints.maxWidth / 375.0;
                final heightScale = constraints.maxHeight / 812.0;
                final orbScale = widthScale *
                    TabBreathPhase.layoutSizeBoost *
                    (isNight ? 0.88 : 1.0);
                final orbExpansion = 195 * orbScale;
                final orbInner = 190 * orbScale;

                return Stack(
                  children: [
                    Positioned(
                      top: isNight ? 155 * heightScale : 142 * heightScale,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isNight
                                  ? 'Your Recovery Space\nis ready!'
                                  : 'Your Calm Space\nis ready!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: AppFonts.platformFamily,
                                fontSize: 25,
                                fontWeight: FontWeight.w600,
                                fontStyle: FontStyle.normal,
                                height: 40 / 28,
                                color: isNight ? Colors.white : AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 13 * heightScale),
                            Container(
                              width: 272 * widthScale,
                              height: 1,
                              decoration: BoxDecoration(
                                gradient: isNight
                                    ? AppColors.onboardingDividerGradientNight
                                    : AppColors.onboardingDividerGradient,
                              ),
                            ),
                            SizedBox(height: 10 * heightScale),
                            Text(
                              'How would you like to continue?',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 17 * widthScale,
                                fontWeight: FontWeight.w400,
                                color: isNight ? Colors.white : textColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top:  isNight ? 260 : 300 * heightScale,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: SizedBox(
                          width:  isNight ? 330 : orbExpansion,
                          height:  isNight ? 330 : orbExpansion,
                          child: BreathingOrb(
                            controller: controller.breathingController,
                            layoutScale: widthScale,
                            width:  isNight ? 300 : orbInner,
                            height:  isNight ? 300 : orbInner,
                            assetPath: sphereAsset,
                            variant: isNight
                                ? BreathingOrbVariant.night
                                : BreathingOrbVariant.day,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 47 * widthScale,
                      right: 47 * widthScale,
                      bottom : 50 * heightScale,
                      child: Column(
                        children: [
                          _ActionPill(
                            width: 283 * widthScale,
                            label: '',
                            onTap: controller.onContinueToDriftPressed,
                            isNight: isNight,
                            isPrimary: true,
                          ),
                          SizedBox(height: 10 * heightScale),
                          _ActionPill(
                            width: 283 * widthScale,
                            label: 'Save my space',
                            onTap: controller.onSaveMySpacePressed,
                            isNight: isNight,
                            isPrimary: false,
                          ),
                          SizedBox(height: 10 * heightScale),
                          GestureDetector(
                            onTap: controller.goToLoginFromRecovery,
                            behavior: HitTestBehavior.opaque,
                            child: Text(
                              'I Already have a space. Login',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11 * widthScale,
                                fontWeight: FontWeight.w500,
                                color: textColor,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      }),
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.width,
    required this.label,
    required this.onTap,
    required this.isNight,
    required this.isPrimary,
  });

  final double width;
  final String label;
  final VoidCallback onTap;
  final bool isNight;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final borderColor = isNight
        ? const Color(0x80D9C6F0)
        : Colors.white.withValues(alpha: 0.7);
    final fillColor = isNight
        ? const Color(0x33FFFFFF)
        : Colors.white.withValues(alpha: 0.14);
    final textColor = isNight
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF5C539E);

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: width,
          height: isPrimary ? 55 : 50,
          child: Stack(
            alignment: Alignment.center,
            children: [
               if ( isPrimary)
                Positioned.fill(
                  child: Image.asset(
                    'assets/images/driftButton.png',
                    fit: BoxFit.fill,
                  ),
                )
              else if (!isPrimary)
                Positioned.fill(
                  child: Image.asset(
                    'assets/images/tileBck.png',
                    fit: BoxFit.fill,
                  ),
                )
              else
                Positioned.fill(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        color: isPrimary ? fillColor : Colors.white,
                        border: Border.all(color: borderColor, width: 0.8),
                      ),
                    ),
                  ),
                ),
              Align(
                alignment: const Alignment(0, -0.1),
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w400,
                    fontSize: isPrimary ? 15 : 13 ,
                    color: isNight
    ? (isPrimary ? AppColors.textDark : Colors.white)
    : AppColors.textDark ,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
