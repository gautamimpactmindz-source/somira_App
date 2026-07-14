import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/theme/app_tab_flow_theme.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../../../shared/widgets/custom_top_app_bar.dart';
import '../../../shared/widgets/shimmer_network_image.dart';
import '../../calm/views/calm_flow_step_view.dart';
import '../../calm/views/calming_sound_journey_view.dart';
import '../../calm/views/gentle_focus_view.dart';
import 'restful_week_sleep_sounds_view.dart';
import '../../tabs/views/tabs_root_view.dart';
import '../models/sub_feature_flow.dart';
import '../services/home_sub_features_service.dart';

class RestfulWeekController extends GetxController {
  RestfulWeekController({
    required this.featureId,
    required this.screenTitle,
    required this.sourceTab,
  });

  final String featureId;
  final String screenTitle;
  final AppBottomTab sourceTab;

  bool loading = true;
  String? error;
  List<SubFeatureFlow> flows = [];

  @override
  void onInit() {
    super.onInit();
    if (featureId.trim().isEmpty) {
      loading = false;
      error = 'Missing feature id.';
      update();
      return;
    }
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final result =
          await HomeSubFeaturesService.instance.fetchSubFeatures(featureId);
      flows = result.flows;
      error = null;
    } catch (e) {
      error = e.toString();
      flows = [];
    } finally {
      loading = false;
      if (!isClosed) {
        update();
      }
    }
  }

  void onFlowTap(SubFeatureFlow flow) {
    final id = flow.id.trim();
    if (id.isEmpty) return;
    final t = flow.title.trim().toLowerCase();

    if (t.contains('gentle focus')) {
      Get.to(() => GentleFocusView(flowId: id, activeTab: sourceTab));
      return;
    }
    if (t.contains('calming sound')) {
      Get.to(() => CalmingSoundJourneyView(flowId: id, activeTab: sourceTab));
      return;
    }
    if (t.contains('breathing')) {
      Get.to(
        () => CalmFlowStepView(
          flowId: id,
          fallbackTitle: flow.title,
          fallbackContent: flow.description,
          activeTab: sourceTab,
          hideSubtitle: true,
          suppressBreathingOrb: true,
        ),
      );
      return;
    }
    if (t.contains('sleep')) {
      Get.to(
        () => RestfulWeekSleepSoundsView(
          screenTitle: flow.title.isNotEmpty ? flow.title : 'Sleep Sounds',
          activeTab: sourceTab,
        ),
      );
      return;
    }

    Get.to(
      () => CalmFlowStepView(
        flowId: id,
        fallbackTitle: flow.title,
        fallbackContent: flow.description,
        activeTab: sourceTab,
      ),
    );
  }
}

class RestfulWeekView extends StatelessWidget {
  const RestfulWeekView({
    super.key,
    required this.featureId,
    this.screenTitle = 'Featured',
    this.sourceTab = AppBottomTab.discover,
  });

  final String featureId;
  final String screenTitle;
  final AppBottomTab sourceTab;

  @override
  Widget build(BuildContext context) {
    final tag = featureId.trim().isEmpty ? 'restful_week_empty' : featureId.trim();
    final tab = sourceTab;
    return GetBuilder<RestfulWeekController>(
      tag: tag,
      init: RestfulWeekController(
        featureId: featureId,
        screenTitle: screenTitle,
        sourceTab: sourceTab,
      ),
      global: true,
      builder: (controller) {
        final title = controller.screenTitle.isNotEmpty
            ? controller.screenTitle
            : screenTitle;
        return Scaffold(
          body: AppBackground.custom(
            backgroundAsset: tab.flowScreenBackgroundAsset,
            child: SafeArea(
              top: false,
              left: false,
              right: false,
              bottom: false,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final widthScale = constraints.maxWidth / 375.0;
                  final heightScale = constraints.maxHeight / 812.0;

                  return Stack(
                    children: [
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: CustomTopAppBar(
                          title: title,
                          onBackPressed: Get.back,
                          titleColor: tab.flowAppBarTitleColor,
                          backIconColor: tab.flowAppBarBackIconColor,
                        ),
                      ),
                      Positioned(
                        top: 158,
                        left: 25 * widthScale,
                        right: 25 * widthScale,
                        bottom: 90 * heightScale,
                        child: _RestfulBody(
                          controller: controller,
                          widthScale: widthScale,
                          heightScale: heightScale,
                          contentColor: tab.flowPrimaryTextColor,
                        ),
                      ),
                      Positioned(
                        left: 0 * widthScale,
                        right: 0 * widthScale,
                        bottom: 0 * heightScale,
                        child: AppBottomNavBar(
                          activeTab: tab,
                          onTabSelected: (t) {
                            switch (t) {
                              case AppBottomTab.discover:
                                Get.off(() => const TabsRootView(
                                    initialTab: AppBottomTab.discover));
                                break;
                              case AppBottomTab.calm:
                                Get.off(() => const TabsRootView(
                                    initialTab: AppBottomTab.calm));
                                break;
                              case AppBottomTab.sleep:
                                Get.off(() => const TabsRootView(
                                    initialTab: AppBottomTab.sleep));
                                break;
                              case AppBottomTab.morning:
                                Get.off(() => const TabsRootView(
                                    initialTab: AppBottomTab.morning));
                                break;
                              case AppBottomTab.profile:
                                Get.off(() => const TabsRootView(
                                    initialTab: AppBottomTab.profile));
                                break;
                            }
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
        );
      },
    );
  }
}

class _RestfulBody extends StatelessWidget {
  const _RestfulBody({
    required this.controller,
    required this.widthScale,
    required this.heightScale,
    required this.contentColor,
  });

  final RestfulWeekController controller;
  final double widthScale;
  final double heightScale;
  final Color contentColor;

  @override
  Widget build(BuildContext context) {
    if (controller.loading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (controller.error != null) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(16 * widthScale),
          child: Text(
            controller.error!,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14 * widthScale,
              color: contentColor,
            ),
          ),
        ),
      );
    }
    if (controller.flows.isEmpty) {
      return Center(
        child: Text(
          'No flows for this feature yet.',
          style: TextStyle(
            fontSize: 14 * widthScale,
            color: contentColor,
          ),
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.zero,
      physics: const BouncingScrollPhysics(),
      itemCount: controller.flows.length,
      separatorBuilder: (context, index) => SizedBox(height: 5 * heightScale),
      itemBuilder: (context, index) {
        final flow = controller.flows[index];
        return _RestfulActionTile(
          label: flow.title.isNotEmpty ? flow.title : 'Flow',
          subtitle: flow.description,
          iconUrl: flow.iconUrl,
          fallbackIconAsset: _iconAssetForFlowTitle(flow.title),
          widthScale: widthScale,
          heightScale: heightScale,
          titleColor: contentColor,
          subtitleColor: contentColor.withValues(alpha: 0.75),
          onTap: () => controller.onFlowTap(flow),
        );
      },
    );
  }
}

String _iconAssetForFlowTitle(String title) {
  final t = title.toLowerCase();
  if (t.contains('calming sound')) return 'assets/images/calmingSound.png';
  if (t.contains('breathing')) return 'assets/images/breathingTime.png';
  if (t.contains('gentle focus')) return 'assets/images/gentleFocus.png';
  if (t.contains('sleep')) return 'assets/images/groundingexercise.png';
  return 'assets/images/breathingTime.png';
}

class _RestfulActionTile extends StatelessWidget {
  const _RestfulActionTile({
    required this.label,
    required this.subtitle,
    required this.iconUrl,
    required this.fallbackIconAsset,
    required this.widthScale,
    required this.heightScale,
    required this.titleColor,
    required this.subtitleColor,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final String iconUrl;
  final String fallbackIconAsset;
  final double widthScale;
  final double heightScale;
  final Color titleColor;
  final Color subtitleColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final h = 100 * heightScale;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          height: h,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            image: const DecorationImage(
              image: AssetImage('assets/images/tileBck.png'),
              fit: BoxFit.fill,
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 18 * widthScale),
            child: Row(
              children: [
                SizedBox(width: 8 * widthScale),
                SizedBox(
                  width: 37 * widthScale,
                  height: 37 * widthScale,
                  child: _FlowIcon(
                    iconUrl: iconUrl,
                    fallbackAsset: fallbackIconAsset,
                  ),
                ),
                SizedBox(width: 14 * widthScale),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14 * widthScale,
                          fontWeight: FontWeight.w600,
                          color: titleColor,
                        ),
                      ),
                      if (subtitle.trim().isNotEmpty)
                        Padding(
                          padding: EdgeInsets.only(top: 4 * heightScale),
                          child: Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11 * widthScale,
                              fontWeight: FontWeight.w500,
                              color: subtitleColor,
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
      ),
    );
  }
}

class _FlowIcon extends StatelessWidget {
  const _FlowIcon({
    required this.iconUrl,
    required this.fallbackAsset,
  });

  final String iconUrl;
  final String fallbackAsset;

  @override
  Widget build(BuildContext context) {
    final url = iconUrl.trim();
    if (url.isEmpty) {
      return Image.asset(fallbackAsset, fit: BoxFit.contain);
    }
    return ShimmerNetworkImage(
      imageUrl: url,
      fit: BoxFit.contain,
      tone: AppShimmerTone.light,
      errorBuilder: (context, error, stackTrace) {
        return Image.asset(fallbackAsset, fit: BoxFit.contain);
      },
    );
  }
}
