import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/onboarding_controller.dart';
import '../../../shared/widgets/app_background.dart';
import 'widgets/begin_button.dart';
import 'widgets/breathing_orb.dart';
import '../../../shared/animation/tab_breath_phase.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_fonts.dart';

class OnboardingScreen3View extends StatelessWidget {
  const OnboardingScreen3View({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OnboardingController>();

    return Scaffold(
      body: AppBackground.onboarding(
        child: SafeArea(
          top: false,
          left: false,
          right: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scale = (constraints.maxHeight / 860)
                  .clamp(0.72, 1.0)
                  .toDouble();

              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 30,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(height: 119 * scale),
                    Text(
                      "You’ve arrived\nsomewhere calm",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppFonts.platformFamily,
                        fontSize: 25,
                        fontWeight: FontWeight.w600,
                        fontStyle: FontStyle.normal,
                        height: 40 / 28,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 12 * scale),
                    SizedBox(
                      width: 272 * scale,
                      height: 1,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: AppColors.onboardingDividerGradient,
                        ),
                      ),
                    ),
                    SizedBox(height: 15 * scale),
                    Text(
                      'Let the noise fade',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 18 * scale,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 27 * scale),
                    Center(
                      child: SizedBox(
                        width: 210 * scale * TabBreathPhase.layoutSizeBoost,
                        height: 210 * scale * TabBreathPhase.layoutSizeBoost,
                        child: BreathingOrb(
                          controller: controller.breathingController,
                          layoutScale: scale,
                          width: 200 * scale * TabBreathPhase.layoutSizeBoost,
                          height: 200 * scale * TabBreathPhase.layoutSizeBoost,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Align(
                      alignment: Alignment.center,
                      child: BeginButton(
                        onTap: controller.goToNextFromOnboardingScreen3,
                        gradientColors: const [
                          Color(0xFF5A4EE4),
                          Color(0xFFB582E5),
                        ],
                        text: 'Enter your space',
                        backgroundImageAsset: 'assets/images/whiteButton.png',
                      ),
                    ),
                    SizedBox(height: 40 * scale),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
