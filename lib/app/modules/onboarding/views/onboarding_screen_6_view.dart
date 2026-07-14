import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/onboarding_controller.dart';
import '../models/onboarding_need.dart';
import '../../../shared/animation/tab_breath_phase.dart';
import '../../../shared/widgets/app_background.dart';
import 'widgets/begin_button.dart';
import 'widgets/breathing_orb.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_fonts.dart';

class OnboardingScreen6View extends StatelessWidget {
  const OnboardingScreen6View({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OnboardingController>();

    return Scaffold(
      body: Obx(() {
        final isNight =
            controller.currentVisualTheme == OnboardingVisualTheme.night;
        final textColor = isNight
            ? const Color(0xFFD9C6F0)
            : AppColors.textPrimary;

        return AppBackground.custom(
          backgroundAsset: isNight
              ? 'assets/images/nightbck.png'
              : 'assets/images/homeBCK.png',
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
                final orbBaseSize = isNight ? 205.0 : 240.0;
                final orbSide =
                    orbBaseSize * widthScale * TabBreathPhase.layoutSizeBoost;

                return Stack(
                  children: [
                    Positioned(
                      top: 140 * heightScale,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isNight
                                  ? 'Your Sleep Space\nis waiting!'
                                  : 'Your Calm Space\nis waiting',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: AppFonts.platformFamily,
                                fontSize: 28,
                                fontWeight: FontWeight.w600,
                                fontStyle: FontStyle.normal,
                                height: 40 / 28,
                                color: isNight ? Colors.white : textColor,
                              ),
                            ),
                            SizedBox(height: 13 * heightScale),
                            SizedBox(
                              width: 272 * widthScale,
                              height: 1,
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: isNight
                                      ? AppColors.onboardingDividerGradientNight
                                      : AppColors.onboardingDividerGradient,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 245 * heightScale,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: SizedBox(
                          width: 320 * widthScale,
                          child: Text(
                            'How would you like to continue?',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 16 * widthScale,
                              fontWeight: FontWeight.w400,
                              height: 21 / 16,
                              color: isNight ? Colors.white : textColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: isNight ? 250 : 300 * heightScale,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: SizedBox(
                          width: isNight ? 350 : orbSide / 1.25,
                          height: isNight ? 350 : orbSide / 1.25,
                          child: BreathingOrb(
                            controller: controller.breathingController,
                            layoutScale: widthScale,
                            width: isNight ? 350 : orbSide / 1.25,
                            height: isNight ? 350 : orbSide / 1.25,
                            variant: isNight
                                ? BreathingOrbVariant.night
                                : BreathingOrbVariant.day,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 125 * heightScale,
                      child: Center(
                        child: BeginButton(
                          onTap: controller.onScreen6ContinuePressed,
                          gradientColors: const [
                            Color(0xFF5A4EE4),
                            Color(0xFFB582E5),
                          ],
                          text: 'Continue Your Calm',
                          backgroundImageAsset:
                              'assets/images/whiteButton.png',
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 80,
                      child: Center(
                        child: Text(
                          'Your routines stay saved',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13 * widthScale,
                            fontWeight: FontWeight.w400,
                            color: isNight ? Colors.white : textColor,
                            height: 1.2,
                          ),
                        ),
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
