import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/layout/system_bottom_inset.dart';
import '../../../shared/controllers/playback_access_controller.dart';
import '../../../shared/services/playback_access_gate.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/playback_lock_badge.dart';
import '../../../shared/widgets/shimmer_network_image.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../models/calm_flow_item.dart';
import '../services/calm_flow_service.dart';
import 'calming_sound_journey_view.dart';
import 'calm_flow_step_view.dart';
import 'gentle_focus_view.dart';
import 'grounding_exercise_view.dart';
import 'melt_away_anxiety_view.dart';
import 'three_min_reset_view.dart';
import '../controllers/calm_controller.dart';

class BreathingTimerView extends GetView<CalmController> {
   BreathingTimerView({super.key});

  final CalmController controller =
    Get.put(CalmController());

  @override
  Widget build(BuildContext context) {
    return AppBackground.calm(
        child: SafeArea(
          top: false,
          left: false,
          right: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final widthScale = constraints.maxWidth / 375.0;
              final heightScale = constraints.maxHeight / 812.0;

              final bottomInset = appBottomNavBarContentReserve(context);

              return Stack(
                children: [
                  Positioned(
                    top: 30,
                    left: 30,
                    right: 30,
                    child: Container(
                      height: 120 * heightScale,
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.transparent,
                            offset: Offset(0, 2),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      alignment: Alignment.bottomCenter,
                      padding: EdgeInsets.only(bottom: 16 * heightScale),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            'Take a moment to reset',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              fontStyle: FontStyle.normal,
                              height: 1.0,
                              color: const Color(0xFFFFFFFF),
                              shadows: const [
                                Shadow(
                                  color: Color(0xA3000000),
                                  offset: Offset(0, 0),
                                  blurRadius: 2,
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 5.84 * heightScale),
                          Text(
                            'What do you need right now?',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11 * widthScale,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFFFFFFF),
                              shadows: const [
                                Shadow(
                                  color: Color(0xA3000000),
                                  offset: Offset(0, 0),
                                  blurRadius: 2,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.only(bottom: bottomInset),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 23 * widthScale,
                      ),
                      child: Column(
                        children: [
                          SizedBox(height: 130 * heightScale),
                          SizedBox(height: 30 * heightScale),
                         Obx(() {
  if (controller.loading.value) {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }

  final list = controller.displayFlows;

  return GetBuilder<PlaybackAccessController>(
    builder: (_) {
      return Column(
        children: [
          for (var i = 0; i < list.length; i++) ...[
            _CalmActionTile(
              widthScale: widthScale,
              heightScale: heightScale,
              iconAsset: _fallbackIconAssetForTitle(
                list[i].title,
              ),
              iconUrl: list[i].iconUrl,
              title: list[i].title,
              subtitle: list[i].description,
              isLocked: PlaybackAccessGate.isCalmFlowLocked(list[i].title),
              onTap: _buildCalmTileTap(list[i]),
            ),

            if (i != list.length - 1)
              SizedBox(height: 5 * heightScale),
          ],
        ],
      );
    },
  );
}),
                          //autoRemoval : false,
  
                          SizedBox(height: 30 * heightScale),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      );
  }
}

class CalmView extends BreathingTimerView {
   CalmView({super.key});
}

const _fallbackCalmFlows = [
  CalmFlowItem(
    id: '',
    title: '3-Minute Reset',
    description: 'Quick refresh',
    iconUrl: '',
    duration: 0,
  ),
  CalmFlowItem(
    id: '',
    title: 'Melt Anxiety Away',
    description: 'Calm your mind',
    iconUrl: '',
    duration: 0,
  ),
  CalmFlowItem(
    id: '',
    title: 'Grounding Exercise',
    description: 'Feel centered',
    iconUrl: '',
    duration: 0,
  ),
  CalmFlowItem(
    id: '',
    title: 'Breathing Timer',
    description: 'Feel Guided breathing',
    iconUrl: '',
    duration: 0,
  ),
  CalmFlowItem(
    id: '',
    title: 'Gentle Focus',
    description: 'Settle into concentration',
    iconUrl: '',
    duration: 0,
  ),
  CalmFlowItem(
    id: '',
    title: 'Calming Sound Journey',
    description: '',
    iconUrl: '',
    duration: 0,
  ),
];

String _fallbackIconAssetForTitle(String title) {
  switch (title.trim().toLowerCase()) {
    case '3-minute reset':
      return 'assets/images/breathingTime.png';
    case 'melt anxiety away':
      return 'assets/images/meltAnxiety.png';
    case 'grounding exercise':
      return 'assets/images/groundingexercise.png';
    case 'breathing timer':
      return 'assets/images/breathingTime.png';
    case 'gentle focus':
      return 'assets/images/gentleFocus.png';
    case 'Calming Sound Journey':
      return 'assets/images/calmingSound.png';
    default:
      return 'assets/images/breathingTime.png';
  }
}

VoidCallback? _buildCalmTileTap(CalmFlowItem item) {
  final base = _resolveCalmTileNavigation(item);
  if (base == null) return null;
  return () {
    PlaybackAccessGate.interceptIfLocked(
      locked: PlaybackAccessGate.isCalmFlowLocked(item.title),
      onAllowed: base,
    );
  };
}

VoidCallback? _resolveCalmTileNavigation(CalmFlowItem item) {
  final normalizedTitle = item.title.trim().toLowerCase();
  if (normalizedTitle == '3-minute reset') {
    if (item.id.isEmpty) return null;
    return () => Get.to(
          () => ThreeMinResetView(
            flowId: item.id,
            activeTab: AppBottomTab.calm,
            backgroundAsset: 'assets/images/calmBck.png',
          ),
        );
  }
  if (normalizedTitle == 'melt anxiety away') {
    return () => Get.to(() => MeltAwayAnxietyView(flowId: item.id));
  }
  if (normalizedTitle == 'grounding exercise') {
    return () => Get.to(() => GroundingExerciseView(flowId: item.id));
  }
  if (normalizedTitle == 'breathing timer') {
    if (item.id.isEmpty) return null;
    return () => Get.to(
          () => CalmFlowStepView(
            flowId: item.id,
            fallbackTitle: item.title,
            fallbackContent: item.description,
            activeTab: AppBottomTab.calm,
          ),
        );
  }
  if (normalizedTitle == 'gentle focus') {
    return () => Get.to(
          () => GentleFocusView(
            flowId: item.id,
            activeTab: AppBottomTab.calm,
          ),
        );
  }
  if (normalizedTitle == 'calming sound journey') {
    if (item.id.isEmpty) return null;
    return () => Get.to(
          () => CalmingSoundJourneyView(
            flowId: item.id,
            activeTab: AppBottomTab.calm,
          ),
        );
  }
  if (item.id.isEmpty) return null;
  return () => Get.to(
        () => CalmFlowStepView(
          flowId: item.id,
          fallbackTitle: item.title,
          fallbackContent: item.description,
          activeTab: AppBottomTab.calm,
        ),
      );
}

class _CalmActionTile extends StatelessWidget {
  const _CalmActionTile({
    required this.widthScale,
    required this.heightScale,
    required this.iconAsset,
    required this.iconUrl,
    required this.title,
    required this.subtitle,
    this.isLocked = false,
    this.onTap,
  });

  final double widthScale;
  final double heightScale;
  final String iconAsset;
  final String iconUrl;
  final String title;
  final String subtitle;
  final bool isLocked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 326 * widthScale,
      height: 75 * heightScale,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            image: const DecorationImage(
              image: AssetImage('assets/images/calmTile.png'),
              fit: BoxFit.fill,
            ),
          ),
          child: Stack(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16 * widthScale),
                child: Row(
                  children: [
                    SizedBox(width: 15 * widthScale),
                    SizedBox(
                      width: 38 * widthScale,
                      height: 38 * widthScale,
                      child: _buildIcon(),
                    ),
                    SizedBox(width: 14 * widthScale),
                    Expanded(
                      child: Transform.translate(
                        offset: Offset(0, -5 * heightScale),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                fontSize: 16 * widthScale,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF5C64A6),
                                height: 1.1,
                              ),
                            ),
                            SizedBox(height: 4 * heightScale),
                            Text(
                              subtitle,
                              style: TextStyle(
                                fontSize: 12 * widthScale,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF5C64A6),
                                height: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              PlaybackLockBadge(
                visible: isLocked,
                size: 16 * widthScale,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIcon() {
    final url = iconUrl.trim();
    if (url.isEmpty) {
      return Image.asset(
        iconAsset,
        fit: BoxFit.contain,
      );
    }
    return ShimmerNetworkImage(
      imageUrl: url,
      width: 38 * widthScale,
      height: 38 * widthScale,
      fit: BoxFit.contain,
      tone: AppShimmerTone.muted,
      errorBuilder: (context, error, stackTrace) {
        return Image.asset(
          iconAsset,
          fit: BoxFit.contain,
        );
      },
    );
  }
}

