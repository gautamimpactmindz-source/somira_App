import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:somira/app/app.dart';

import '../../../shared/auth/auth_storage.dart';
import '../../../shared/animation/tab_breath_phase.dart';
import '../../../shared/widgets/shimmer_network_image.dart';
import '../../../shared/auth/profile_session.dart';
import '../../profile/controllers/profile_controller.dart';
import '../controllers/sleep_view_controller.dart';

class SleepView extends StatelessWidget {
  const SleepView({super.key});

  @override
  Widget build(BuildContext context) {
    ensureProfileControllerIfLoggedIn();
    return GetBuilder<SleepViewController>(
      builder: (controller) => ScrollConfiguration(
        behavior: const _SleepViewScrollBehavior(),
        child: LayoutBuilder(
        builder: (context, constraints) {
          final widthScale = constraints.maxWidth / 375.0;
          final heightScale = constraints.maxHeight / 812.0;
          final sleepOrbSide =
              400 * widthScale * TabBreathPhase.layoutSizeBoost * 0.95;
          final nightSphereTapHeight = math.max(
            sleepOrbSide,
            254 * heightScale,
          );
          final onSphereTap = controller.nightFlowLoading
              ? null
              : () => unawaited(controller.toggleSleepMelodyOnSphereTap());

          return SizedBox(
            width: constraints.maxWidth,
            height: constraints.maxHeight,
            child: Stack(
            clipBehavior: Clip.hardEdge,
            fit: StackFit.expand,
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
                    Positioned(
                      top: 130 * heightScale,
                      left: 0,
                      right: 0,
                      child: Column(
                        children: [
                          _EveningGreetingText(widthScale: widthScale),
                          SizedBox(height: 10 * heightScale),
                          Text(
                            'Let’s slow down',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 26 * widthScale,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      top: 160 * heightScale,
                      left: 0,
                      right: 0,
                      child: AbsorbPointer(
                        absorbing: controller.nightFlowLoading,
                        child: GestureDetector(
                        onTap: onSphereTap,
                        behavior: HitTestBehavior.opaque,
                        child: SizedBox(
                          width: double.infinity,
                          height: nightSphereTapHeight,
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.topCenter,
                            children: [
                              AnimatedBuilder(
                                animation: controller.sphereAnimationController,
                                builder: (context, child) {
                                  final scale = TabBreathPhase.scale(
                                    controller.sphereAnimationController.value,
                                  );
                                  return Transform.scale(
                                    scale: scale,
                                    child: child,
                                  );
                                },
                                child: SizedBox(
                                  width: sleepOrbSide,
                                  height: sleepOrbSide,
                                  child: Image.asset(
                                    'assets/images/nightSphere.png',
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                              if (controller.nightFlowLoading)
                                Positioned(
                                  top: sleepOrbSide * 0.38,
                                  child: SizedBox(
                                    width: 32 * widthScale,
                                    height: 32 * widthScale,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white.withValues(alpha: 0.9),
                                    ),
                                  ),
                                ),
                              Positioned(
                                top: 130 * heightScale,
                                left: 0,
                                right: 0,
                                child: Column(
                                  children: [
                                    Image.asset(
                                      'assets/images/sleepIcon.png',
                                      width: 26.5 * widthScale,
                                      height: 26.5 * heightScale,
                                      fit: BoxFit.contain,
                                    ),
                                    SizedBox(height: 14 * heightScale),
                                    Text(
                                      controller.sleepSphereActionLabel(),
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 25 * widthScale,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.white,
                                      ),
                                    ),
                                    SizedBox(height: 10 * heightScale),
                                    Container(
                                      width: 125 * widthScale,
                                      height: 0.5 * heightScale,
                                      color: Colors.white,
                                    ),
                                    SizedBox(height: 16 * heightScale),
                                    Text(
                                      controller.alarmLine(context),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 15 * widthScale,
                                        fontWeight: FontWeight.w400,
                                        color: Colors.white,
                                      ),
                                    ),
                                    SizedBox(height: 5 * heightScale),
                                    Text(
                                      controller.displaySoundBehaviour(),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 11 * widthScale,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      ),
                    ),
                    Positioned(
                    //  top: 580 * heightScale,
                      left: 0,
                      right: 0,
                      bottom : 200 * heightScale,
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if ((controller.displaySoundIconUrl ?? '').isNotEmpty) ...[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12 * widthScale),
                                  child: ShimmerNetworkImage(
                                    imageUrl: controller.displaySoundIconUrl!,
                                    width:  24* widthScale,
                                    height: 24 * widthScale,
                                    fit: BoxFit.fill,
                                    tone: AppShimmerTone.dark,
                                    errorBuilder: (_, _, _) => Icon(
                                      Icons.message,
                                      size: 18 * widthScale,
                                      color: Colors.white.withValues(alpha: 0.9),
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8 * widthScale),
                              ],
                              Flexible(
                                child: Text(
                                  controller.displaySoundName(),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 16 * widthScale,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white.withValues(alpha: 0.95),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (controller.nightFlowError != null) ...[
                            SizedBox(height: 9 * heightScale),
                            Text(
                              controller.nightFlowError!,
                              textAlign: TextAlign.left,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 18 * widthScale,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.75),
                              ),
                            ),
                          ],
                          SizedBox(height: 8 * heightScale),
                          GestureDetector(
                            onTap: () async {
                              if (!AuthStorage.instance.isLoggedIn) {
                                controller.showLoginRequiredForNightFlowEdit();
                                return;
                              }
                              await controller.stopSleepForNavigation();
                              await Get.toNamed(AppRoutes.sleepSoundSelection);
                              await controller.refreshNightFlow();
                            },
                            behavior: HitTestBehavior.opaque,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(width : 10),
                                Text(
                                  'Tap to edit',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 11 * widthScale,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white,
                                    decoration: TextDecoration.underline,
                                    decorationColor: Colors.white,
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
              ),
            ],
          ),
          );
        },
      ),
      ),
    );
  }
}

class _SleepViewScrollBehavior extends ScrollBehavior {
  const _SleepViewScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const NeverScrollableScrollPhysics();
  }

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}

class _EveningGreetingText extends StatelessWidget {
  const _EveningGreetingText({required this.widthScale});

  final double widthScale;

  @override
  Widget build(BuildContext context) {
    ensureProfileControllerIfLoggedIn();
    final style = TextStyle(
      fontFamily: 'Inter',
      fontSize: 16 * widthScale,
      fontWeight: FontWeight.w400,
      color: Colors.white.withValues(alpha: 0.9),
    );
    if (!Get.isRegistered<ProfileController>()) {
      return SizedBox(
        width: double.infinity,
        child: Text(
          'Good evening',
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
          pc.goodEveningGreetingLine,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: style,
        ),
      ),
    );
  }
}
