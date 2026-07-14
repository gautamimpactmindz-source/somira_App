import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/animation/tab_breath_phase.dart';
import '../../../shared/theme/app_tab_flow_theme.dart';
import '../../../shared/widgets/breathing_orb_glow_stack.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../../../shared/widgets/calm_flow_pop_scope.dart';
import '../../../shared/widgets/custom_top_app_bar.dart';
import '../../../shared/widgets/discrete_minutes_slider.dart';
import '../../tabs/views/tabs_root_view.dart';
import '../controllers/gentle_focus_controller.dart';

const _gentleFocusPresetMinutes = [20, 30, 60];

class GentleFocusView extends StatelessWidget {
  const GentleFocusView({
    super.key,
    this.flowId,
    this.activeTab = AppBottomTab.calm,
  });

  final String? flowId;
  final AppBottomTab activeTab;

  Future<void> _leaveToTab(
    GentleFocusController controller,
    AppBottomTab tab,
  ) async {
    await controller.stopPlayback();
    Get.off(() => TabsRootView(initialTab: tab));
  }

  Future<void> _stopAndBack(GentleFocusController controller) async {
    await controller.stopPlayback();
    if (Get.key.currentState?.canPop() ?? false) {
      Get.back<void>();
    } else {
      Get.off(() => TabsRootView(initialTab: activeTab));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tab = activeTab;
    final screenBg = tab.flowScreenBackgroundAsset;
    final contentColor = tab.flowPrimaryTextColor;
    final sliderAccent = tab.flowSliderAccent;

    return GetBuilder<GentleFocusController>(
      init: GentleFocusController(
        flowId: flowId,
        activeTab: activeTab,
      ),
      global: false,
      builder: (controller) {
        final title = controller.step?.title ?? 'Gentle Focus';
        return CalmFlowPopScope(
          onExit: () => _stopAndBack(controller),
          child: Scaffold(
            body: AppBackground.custom(
            backgroundAsset: screenBg,
            child: SafeArea(
              top: false,
              left: false,
              right: false,
              bottom: false,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final widthScale = constraints.maxWidth / 375.0;
                  final heightScale = constraints.maxHeight / 812.0;
                  final gentleOrbSide =
                      280 * widthScale * TabBreathPhase.layoutSizeBoost;
                  return Stack(
                    children: [
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: CustomTopAppBar(
                          title: title,
                          onBackPressed: () {
                            unawaited(
                              CalmFlowPopScope.runExit(
                                () => _stopAndBack(controller),
                              ),
                            );
                          },
                          titleColor: Colors.white,
                          titleShadows: const [
                            Shadow(
                              offset: Offset(0, 1),
                              blurRadius: 4,
                              color: Color(0x63000000),
                            ),
                          ],
                          backIconColor: tab.flowAppBarBackIconColor,
                        ),
                      ),
                      Positioned(
                        top: 210 * heightScale,
                        left: (constraints.maxWidth - gentleOrbSide) / 2,
                        child: SizedBox(
                          width: gentleOrbSide,
                          height: gentleOrbSide,
                          child: BreathingOrbAnimatedGlow(
                            animation: controller.pulseController,
                            diameter: gentleOrbSide,
                            glowColor: const Color(0xFFC4B8F5),
                            child: Image.asset(
                              'assets/images/sphereCalm.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 510 * heightScale,
                        left: 24 * widthScale,
                        right: 24 * widthScale,
                        child: _DurationSelector(
                          widthScale: widthScale,
                          selectedMinutes: controller.selectedMinutes,
                          labelColor: contentColor,
                          onSelect: controller.selectPreset,
                        ),
                      ),
                      Positioned(
                        top: 565 * heightScale,
                        left: 24 * widthScale,
                        right: 24 * widthScale,
                        child: DiscreteMinutesSlider(
                          presetMinutes: _gentleFocusPresetMinutes,
                          valueMinutes: controller.sliderMinutes,
                          enabled: !controller.isPlaying &&
                              !controller.preparingPlayback,
                          sliderAccent: sliderAccent,
                          onChanged: (v) => controller.selectPreset(v.round()),
                        ),
                      ),
                      Positioned(
                        top: 600 * heightScale,
                        left: (constraints.maxWidth - (220 * widthScale)) / 2,
                        child: GestureDetector(
                          onTap: controller.step == null
                              ? null
                              : () {
                                  if (controller.isPlaying) {
                                    unawaited(controller.stopPlayback());
                                  } else {
                                    unawaited(controller.beginPlayback());
                                  }
                                },
                          behavior: HitTestBehavior.opaque,
                          child: SizedBox(
                            width: 220 * widthScale,
                            height: 48 * heightScale,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(22),
                                gradient: const LinearGradient(
                                  begin: Alignment(0, 1),
                                  end: Alignment(0, -1),
                                  colors: [
                                    Color(0xFFE3D8F2),
                                    Color(0xFFF4EBFA),
                                  ],
                                  stops: [0.036, 1.034],
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0xA665849E),
                                    offset: Offset(0, 4),
                                    blurRadius: 9,
                                  ),
                                ],
                              ),
                              child: Center(
                                child: controller.preparingPlayback
                                    ? SizedBox(
                                        width: 20 * widthScale,
                                        height: 20 * widthScale,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: contentColor,
                                        ),
                                      )
                                    : Text(
                                        controller.isPlaying ? 'Pause' : 'Begin',
                                        style: TextStyle(
                                          fontSize: 15 * widthScale,
                                          fontWeight: FontWeight.w400,
                                          color: contentColor,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0 * widthScale,
                        right: 0 * widthScale,
                        bottom: 0 * heightScale,
                        child: AppBottomNavBar(
                          activeTab: tab,
                          onTabSelected: (t) {
                            unawaited(_leaveToTab(controller, t));
                          },
                          widthScale: widthScale,
                          heightScale: heightScale,
                          backgroundAsset: tab.flowDetailNavBarAsset,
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
        );
      },
    );
  }
}

class _DurationSelector extends StatelessWidget {
  const _DurationSelector({
    required this.widthScale,
    required this.selectedMinutes,
    required this.labelColor,
    required this.onSelect,
  });

  final double widthScale;
  final int selectedMinutes;
  final Color labelColor;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 49,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24.5),
        color: Colors.white.withValues(alpha: 0.26),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.9),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          for (final minutes in _gentleFocusPresetMinutes)
            Expanded(
              child: _DurationOption(
                label: '$minutes min',
                active: selectedMinutes == minutes,
                widthScale: widthScale,
                labelColor: labelColor,
                onTap: selectedMinutes != minutes
                    ? () => onSelect(minutes)
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}

class _DurationOption extends StatelessWidget {
  const _DurationOption({
    required this.label,
    required this.active,
    required this.widthScale,
    required this.labelColor,
    this.onTap,
  });

  final String label;
  final bool active;
  final double widthScale;
  final Color labelColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24.5),
        child: Container(
          height: 49,
          decoration: active
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(24.5),
                  color: const Color(0xFFD1D4ED),
                )
              : null,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14 * widthScale,
                fontWeight: FontWeight.w700,
                color: labelColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
