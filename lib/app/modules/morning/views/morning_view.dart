import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app.dart';
import '../../../shared/animation/tab_breath_phase.dart';
import '../../../shared/auth/profile_session.dart';
import '../../../shared/widgets/breathing_orb_glow_stack.dart';
import '../../profile/controllers/profile_controller.dart';
import '../controllers/morning_controller.dart';

/// Registers [MorningController] so tab changes and route pushes can stop audio.
class MorningView extends StatelessWidget {
  const MorningView({super.key, this.autoStartFlow = false});

  final bool autoStartFlow;

  @override
  Widget build(BuildContext context) {
    return _MorningViewHost(
      autoStartFlow: autoStartFlow,
      child: const _MorningViewBody(),
    );
  }
}

class _MorningViewHost extends StatefulWidget {
  const _MorningViewHost({
    required this.autoStartFlow,
    required this.child,
  });

  final bool autoStartFlow;
  final Widget child;

  @override
  State<_MorningViewHost> createState() => _MorningViewHostState();
}

class _MorningViewHostState extends State<_MorningViewHost> {
  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<MorningController>()) {
      Get.put(MorningController(autoStartFlow: widget.autoStartFlow));
    }
  }

  @override
  void dispose() {
    if (Get.isRegistered<MorningController>()) {
      unawaited(Get.find<MorningController>().stopMorningForNavigation());
      Get.delete<MorningController>();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _MorningViewBody extends StatelessWidget {
  const _MorningViewBody();

  @override
  Widget build(BuildContext context) {
    ensureProfileControllerIfLoggedIn();
    return GetBuilder<MorningController>(
      builder: (controller) => LayoutBuilder(
        builder: (context, constraints) {
          final widthScale = constraints.maxWidth / 375.0;
          final heightScale = constraints.maxHeight / 812.0;

          return Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/images/morningBck.png',
                  fit: BoxFit.cover,
                ),
              ),
              if (controller.isMorningFlowPreparing)
                Positioned.fill(
                  child: Center(
                    child: SizedBox(
                      width: 36 * widthScale,
                      height: 36 * widthScale,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Color(0xFF514A97),
                      ),
                    ),
                  ),
                ),
              Stack(
                children: [
                  if (controller.shouldShowStopSoundButton)
                    Positioned(
                      top: 88 * heightScale,
                      right: 18 * widthScale,
                      child: GestureDetector(
                        onTap: () => controller.stopAllMorningSounds(),
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12 * widthScale,
                            vertical: 8 * heightScale,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xCCFFFFFF),
                            borderRadius: BorderRadius.circular(16 * widthScale),
                          ),
                          child: Text(
                            'Stop Sound',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11 * widthScale,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF765D7F),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    top: 130 * heightScale,
                    left: 0,
                    right: 0,
                    child: Column(
                      children: [
                        _MorningGreetingText(widthScale: widthScale),
                        SizedBox(height: 14 * heightScale),
                        Text(
                          'Let the day begin gently',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 26 * widthScale,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF765D7F),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 130 * heightScale,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: BreathingOrbAnimatedGlow(
                        animation: controller.sphereAnimationController,
                        diameter:
                            400 *
                            widthScale *
                            TabBreathPhase.layoutSizeBoost,
                        glowColor: const Color(0xFFC4B8F5),
                        child: SizedBox(
                          width:
                              300 *
                              widthScale *
                              TabBreathPhase.layoutSizeBoost,
                          height:
                              300 *
                              widthScale *
                              TabBreathPhase.layoutSizeBoost,
                          child: Image.asset(
                            'assets/images/morningSphere.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 300 * heightScale,
                    left: 0,
                    right: 0,
                    child: Builder(
                      builder: (context) {
                        final line2 = controller.orbSubtitleLine2();
                        const textColor = Color(0xFF765D7F);
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset(
                              'assets/images/sun.png',
                              width: 90 * widthScale,
                              height: 45 * widthScale,
                              fit: BoxFit.contain,
                            ),
                            SizedBox(height: 14 * heightScale),
                            Text(
                              controller.orbTitle(),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 18 * widthScale,
                                fontWeight: FontWeight.w600,
                                color: textColor,
                              ),
                            ),
                            SizedBox(height: 15 * heightScale),
                            Container(
  width: 140 * widthScale,
  height: 1,
  decoration: const BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [
        Colors.transparent,
        Color(0xFF5E4C60),
        Colors.transparent,
      ],
    ),
  ),
),
                            SizedBox(height: 10 * heightScale),
                            Text(
                              controller.orbSubtitle(),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13 * widthScale,
                                fontWeight: FontWeight.w400,
                                color: textColor,
                              ),
                            ),
                            if (line2.isNotEmpty) ...[
                              SizedBox(height: 3 * heightScale),
                              Text(
                                line2,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 11.25 * widthScale,
                                  fontWeight: FontWeight.w500,
                                  color: textColor,
                                ),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                  ),
                  Positioned(
                   bottom : 200 * heightScale,
                    left: 0,
                    right: 0,
                    child: Column(
                      children: [
                        Text(
                          controller.nightAlarmLine(context),
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 16 * widthScale,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF765D7F),
                          ),
                        ),
                        SizedBox(height: 13 * heightScale),
                        GestureDetector(
                          onTap: () => Get.toNamed(
                            AppRoutes.morningFullView,
                            arguments: {
                              'soundId': controller.selectedSoundIdFromFlow,
                              'riseStyleId':
                                  controller.selectedRiseStyleIdFromFlow,
                              'practise': controller.selectedPractiseFromFlow,
                            },
                          ),
                          behavior: HitTestBehavior.opaque,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Tap to edit',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 11 * widthScale,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF765D7F),
                                  decoration: TextDecoration.underline,
                                  decorationColor: const Color(0xFF765D7F),
                                ),
                              ),
                              SizedBox(width: 4 * widthScale),
                              Icon(
                                Icons.edit_outlined,
                                size: 11 * widthScale,
                                color: const Color(0xFF6660AB),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MorningGreetingText extends StatelessWidget {
  const _MorningGreetingText({required this.widthScale});

  final double widthScale;

  @override
  Widget build(BuildContext context) {
    ensureProfileControllerIfLoggedIn();
    final style = TextStyle(
      fontFamily: 'Inter',
      fontSize: 16 * widthScale,
      fontWeight: FontWeight.w400,
      color: const Color(0xFF765D7F),
    );
    if (!Get.isRegistered<ProfileController>()) {
      return SizedBox(
        width: double.infinity,
        child: Text(
          'Good morning',
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: style,
        ),
      );
    }
    return GetBuilder<ProfileController>(
      builder: (pc) => SizedBox(
        width: double.infinity,
        child: Text(
          pc.goodMorningGreetingLine,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: style,
        ),
      ),
    );
  }
}
