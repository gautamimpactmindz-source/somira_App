import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/onboarding_controller.dart';
import '../../../shared/animation/tab_breath_phase.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/theme/app_colors.dart';
import 'widgets/begin_button.dart';
import 'widgets/breathing_orb.dart';

class OnboardingScreen1View extends GetView<OnboardingController> {
  const OnboardingScreen1View({super.key});

  @override
  Widget build(BuildContext context) {
    final content = controller.content;

    return Scaffold(
      body: AppBackground.onboarding(
        child: SafeArea(
          top: false,
          left: false,
          right: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final widthScale = constraints.maxWidth / 375.0;
              final scale = (constraints.maxHeight / 860)
                  .clamp(0.72, 1.0)
                  .toDouble();

              const buttonHeight = 55.0;
              // Matches vertical padding around [BeginButton] for a larger hit target.
              const buttonTapExpansion = 20.0;
              const buttonBottomInset = 66.0;

              return Stack(
                alignment: Alignment.topCenter,
                children: [
                  SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                        minWidth: constraints.maxWidth,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          30,
                          30,
                          30,
                          30 +
                              buttonBottomInset +
                              buttonHeight +
                              buttonTapExpansion,
                        ),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  SizedBox(height: 158 * scale),
                                  SizedBox(
                                    width: 288 * scale,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.center,
                                      child: Text(
                                        content.title,
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 25 * scale,
                                          fontWeight: FontWeight.w600,
                                          fontStyle: FontStyle.normal,
                                          height: 40 / 28,
                                          color: AppColors.textPrimary,
                                        ),
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        softWrap: false,
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: 15 * scale),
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
                                    content.subtitle,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 18 * scale,
                                      fontWeight: FontWeight.w400,
                                      height: 21 / 16,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 35 * scale),
                                  SizedBox(
                                    height:
                                        (241 * TabBreathPhase.layoutSizeBoost +
                                            80) *
                                        scale,
                                  ),
                                ],
                              ),
                            ),
                            Positioned(
                              top: (292 * scale - 10)
                                  .clamp(0.0, double.infinity)
                                  .toDouble(),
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
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: buttonBottomInset,
                    child: Center(
                      child: Obx(
                        () {
                          if (!Get.isRegistered<OnboardingController>()) {
                            return SizedBox(
                              height: buttonHeight,
                              width: 220,
                            );
                          }
                          final onboarding = Get.find<OnboardingController>();
                          return BeginButton(
                            onTap: onboarding.goToNextFromOnboardingScreen1,
                            gradientColors: content.buttonGradient,
                            text: content.buttonText,
                            backgroundImageAsset:
                                'assets/images/whiteButton.png',
                            isLoading: onboarding.isBeginResetLoading.value,
                          );
                        },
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
