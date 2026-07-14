import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/onboarding_controller.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/custom_top_app_bar.dart';
import '../../../shared/widgets/glass_container.dart';
import 'widgets/begin_button.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_fonts.dart';
import '../../../shared/widgets/shimmer_network_image.dart';

class OnboardingScreen4View extends StatelessWidget {
  const OnboardingScreen4View({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OnboardingController>();
    final args = Get.arguments;
    final fromProfile =
        args is Map && args['fromProfile'] == true;
    if (fromProfile) {
      // Idempotent guard inside controller prevents repeated network calls.
      controller.preparePreferencesForProfileEdit();
    }

    return Scaffold(
      body: AppBackground.onboarding(
        child: SafeArea(
          top: false,
          left: false,
          right: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scale =
                  (constraints.maxHeight / 860).clamp(0.72, 1.0).toDouble();
              final widthScale = constraints.maxWidth / 375.0;
              final heightScale = constraints.maxHeight / 812.0;

              const designGoalsTop = 240.0;
              const designTileW = 283.0;
              const designTileH = 50.0;
              const designTileRadius = 22.0;
              const designListLeft = 48.0;
              const designIconLeft = 71.47;
              const designIconTop =
                  designGoalsTop + (287.0 - 274.0);

              final tileW = designTileW * widthScale;
              final tileH = designTileH * heightScale;
              final tileRadius = designTileRadius * widthScale;
              final listLeft = designListLeft * widthScale;
              final goalsTop = designGoalsTop * heightScale;

              return Padding(
                padding: EdgeInsets.only(
                  bottom: 30 * heightScale,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (fromProfile)
                      CustomTopAppBar(
                        title: 'Preferences',
                        onBackPressed: Get.back,
                      ),
                    SizedBox(height: fromProfile ? 50 * scale : 153 * scale),
                    Text(
                      "What do you need\nmost right now?",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppFonts.platformFamily,
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        fontStyle: FontStyle.normal,
                        height: 40 / 28,
                        color: AppColors.textPrimary,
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
                    SizedBox(
                      height: (goalsTop -
                              30 * heightScale -
                              135 * scale -
                              (40 / 28 * 28 * 2) -
                              15 * scale -
                              1)
                          .clamp(8.0, 400.0),
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Padding(
                          padding: EdgeInsets.only(left: listLeft),
                          child: SizedBox(
                            width: tileW,
                            child: Obx(() {
                              final loadingPreferences = fromProfile &&
                                  controller.profilePreferencesHydrating.value;
                              if (controller.goalsLoading.value ||
                                  loadingPreferences) {
                                return SizedBox(
                                  height: tileH * 3,
                                  child: const Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }
                              if (controller.goalsError.value != null) {
                                return SizedBox(
                                  width: tileW,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        controller.goalsError.value!,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 14 * scale,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                      SizedBox(height: 16 * scale),
                                      TextButton(
                                        onPressed: () =>
                                            controller.refreshGoals(
                                              forceRefresh: true,
                                              autoSelectFirstWhenLoggedIn:
                                                  !fromProfile,
                                              restoreLocalSelection:
                                                  fromProfile,
                                            ),
                                        child: const Text('Retry'),
                                      ),
                                    ],
                                  ),
                                );
                              }
                              if (controller.goals.isEmpty) {
                                return const SizedBox.shrink();
                              }
                              return ListView.separated(
                                shrinkWrap: true,
                                physics: const BouncingScrollPhysics(),
                                clipBehavior: Clip.none,
                                itemCount: controller.goals.length,
                                separatorBuilder: (context, _) =>
                                    SizedBox(height: 10 * heightScale),
                                itemBuilder: (context, index) {
                                  final goal = controller.goals[index];
                                  return Obx(
                                    () => _NeedOptionTile(
                                      iconUrl: goal.icon.url,
                                      label: goal.title,
                                      scale: scale,
                                      widthScale: widthScale,
                                      heightScale: heightScale,
                                      width: tileW,
                                      height: tileH,
                                      borderRadius: tileRadius,
                                      goalsTop: designGoalsTop,
                                      tileLeft: designListLeft,
                                      iconLeftDesign: designIconLeft,
                                      iconTopDesign: designIconTop,
                                      selected: controller.isGoalSelected(
                                        goal,
                                      ),
                                      onTap: () =>
                                          controller.selectGoal(goal),
                                    ),
                                  );
                                },
                              );
                            }),
                          ),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.center,
                      child: Obx(
                        () => BeginButton(
                          onTap: controller.isSavingPreferences.value
                              ? () {}
                              : (fromProfile
                                  ? controller.updateUserPreferenceAndClose
                                  : controller.savePreferencesAndGoToScreen5),
                          gradientColors: const [
                            Color(0xFF5A4EE4),
                            Color(0xFFB582E5),
                          ],
                          text: controller.isSavingPreferences.value
                              ? 'Please wait...'
                              : (fromProfile ? 'Done' : 'Enter your space'),
                          backgroundImageAsset: 'assets/images/whiteButton.png',
                        ),
                      ),
                    ),
                    SizedBox(height: 41 * scale),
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

class _NeedOptionTile extends StatelessWidget {
  const _NeedOptionTile({
    required this.iconUrl,
    required this.label,
    required this.scale,
    required this.widthScale,
    required this.heightScale,
    required this.width,
    required this.height,
    required this.borderRadius,
    required this.goalsTop,
    required this.tileLeft,
    required this.iconLeftDesign,
    required this.iconTopDesign,
    required this.selected,
    required this.onTap,
  });

  static const _iconWidthDesign = 24.537492752075195;
  static const _iconHeightDesign = 23.0;
  static const _labelColor = Color(0xFF41388C);

  final String iconUrl;
  final String label;
  final double scale;
  final double widthScale;
  final double heightScale;
  final double width;
  final double height;
  final double borderRadius;
  final double goalsTop;
  final double tileLeft;
  final double iconLeftDesign;
  final double iconTopDesign;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(borderRadius);
    final padL = (iconLeftDesign - tileLeft) * widthScale;
    final padT = (iconTopDesign - goalsTop) * heightScale;
    final iconW = _iconWidthDesign * widthScale;
    final iconH = _iconHeightDesign * heightScale;
    final padB = (height - padT - iconH).clamp(4.0, 24.0);
    final padR = 14.0 * (width / 283.0);
    // Design: box-shadow 0px 4px 6px 0px #00000033 (scaled).
    // We render it as a bottom-only shadow strip so it doesn't “halo” the sides.
    final shadowPad =
        (4 * heightScale + 6 * heightScale + 2).ceil().toDouble();

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Shadow caster: 1px line at the tile bottom, clipped to only show
            // below the tile baseline.
            Positioned(
              top: height,
              left: 0,
              width: width,
              height: shadowPad,
              child: IgnorePointer(
                child: ClipRect(
                  child: SizedBox(
                    width: width,
                    height: shadowPad,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Container(
                        width: width,
                        height: 1,
                        decoration: BoxDecoration(
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0x33000000),
                              offset: Offset(0, 4 * heightScale),
                              blurRadius: 6 * heightScale,
                              spreadRadius: 0,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            GlassContainer(
              borderRadius: borderRadius,
              blurSigma: 18,
              borderWidth: 0.5,
              child: SizedBox(
                width: width,
                height: height,
                child: Stack(
                  fit: StackFit.passthrough,
                  children: [
                    if (selected)
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: r,
                            border: Border.all(
                              color: const Color(0xFF8A74F8),
                              width: 1.4,
                            ),
                          ),
                        ),
                      ),
                    Padding(
                      padding: EdgeInsets.only(
                        left: padL,
                        top: padT,
                        right: padR,
                        bottom: padB,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: iconW,
                            height: iconH,
                            child: Center(
                              child: _GoalIcon(
                                url: iconUrl,
                                width: iconW,
                                height: iconH,
                                accent: _labelColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13 / 2 * scale * 2,
                                fontWeight: FontWeight.w400,
                                color: _labelColor,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalIcon extends StatelessWidget {
  const _GoalIcon({
    required this.url,
    required this.width,
    required this.height,
    required this.accent,
  });

  final String url;
  final double width;
  final double height;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final iconSize = (width < height ? width : height).clamp(16.0, 28.0);
    if (url.isEmpty) {
      return Icon(
        Icons.flag_outlined,
        size: iconSize,
        color: accent.withValues(alpha: 0.65),
      );
    }
    return ShimmerNetworkImage(
      imageUrl: url,
      width: width,
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      tone: AppShimmerTone.muted,
      errorBuilder: (context, error, stackTrace) {
        return Icon(
          Icons.flag_outlined,
          size: iconSize,
          color: accent.withValues(alpha: 0.65),
        );
      },
    );
  }
}
