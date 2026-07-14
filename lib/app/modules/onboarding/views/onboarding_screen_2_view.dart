import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/onboarding_controller.dart';
import '../../../shared/widgets/app_background.dart';
import 'widgets/breathing_orb.dart';
import '../../../shared/animation/tab_breath_phase.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_fonts.dart';

class OnboardingScreen2View extends GetView<OnboardingController> {
  const OnboardingScreen2View({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground.onboarding(
        child: SafeArea(
          top: false,
          left: false,
          right: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final widthScale = constraints.maxWidth / 375.0;
              final heightScale = constraints.maxHeight / 812.0;

              return Stack(
                children: [
                  Positioned(
                    top: 177 * heightScale,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: SizedBox(
                        width: 310 * widthScale,
                        child: Text(
                          'Create your calm space',
                          style: TextStyle(
                            fontFamily: AppFonts.platformFamily,
                            fontSize: 25,
                            fontWeight: FontWeight.w600,
                            fontStyle: FontStyle.normal,
                           // height: 21 / 16,
                            color: AppColors.textPrimary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 228 * heightScale,
                    left: (constraints.maxWidth - (272 * widthScale)) / 2,
                    child: SizedBox(
                      width: 272 * widthScale,
                      height: 1,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: AppColors.onboardingDividerGradient,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 240 * heightScale,
                    left: 0,
                    right: 0,
                    child: Text(
                      'Login or sign up to\npersonalize your journey',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 18 * widthScale,
                        fontWeight: FontWeight.w400,
                        height: 21 / 16,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 295 * heightScale,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Transform.rotate(
                        angle: -0.01082,
                        child: SizedBox(
                          width:
                              200 *
                              widthScale *
                              TabBreathPhase.layoutSizeBoost,
                          height:
                              200 *
                              widthScale *
                              TabBreathPhase.layoutSizeBoost,
                          child: BreathingOrb(
                            controller: controller.breathingController,
                            layoutScale: widthScale,
                            width:
                                195 *
                                widthScale *
                                TabBreathPhase.layoutSizeBoost,
                            height:
                                195 *
                                widthScale *
                                TabBreathPhase.layoutSizeBoost,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 560 * heightScale,
                    //bottom: 180 * heightScale,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _LoginButton(onTap: controller.onLoginPressed),
                        SizedBox(height: 22 * heightScale),
                        GestureDetector(
                          onTap: controller.onSignUpPressed,
                          child: Text(
                            'Sign up',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13 * widthScale,
                              fontWeight: FontWeight.w400,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        // Keep the same bottom-column height as the old layout
                        // (skip is positioned separately below).
                        SizedBox(height: 32 * heightScale + 50 * widthScale),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 78 * heightScale,
                    child: Center(
                      child: _SkipButton(
                        onTap: controller.goToOnboardingScreen3,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LoginButton extends StatelessWidget {
  const _LoginButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 283,
        height: 53,
        child: Image.asset('assets/images/loginImg.png', fit: BoxFit.fill),
      ),
    );
  }
}

class _SkipButton extends StatelessWidget {
  const _SkipButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 263,
      height: 48,
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/whiteButton.png',
                fit: BoxFit.fill,
              ),
            ),
            Align(
              alignment: Alignment(0, -0.21),
              child: Text(
                'Skip for now',
                style: TextStyle(
                  fontFamily: AppFonts.platformFamily,
                  color: AppColors.textDark,
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
