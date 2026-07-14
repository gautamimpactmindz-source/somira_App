import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../../../shared/widgets/custom_top_app_bar.dart';
import '../../tabs/views/tabs_root_view.dart';

class StressReliefView extends StatelessWidget {
  const StressReliefView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground.custom(
        backgroundAsset: 'assets/images/homeBCK.png',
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
                      title: 'Stress Relief',
                      onBackPressed: Get.back,
                    ),
                  ),
                  Positioned(
                    top: 158 * heightScale,
                    left: 25 * widthScale,
                    right: 25 * widthScale,
                    bottom: 90 * heightScale,
                    child: Column(
                      children: const [
                        _StressReliefActionTile(
                          label: 'Calming Sound Journey',
                          iconAsset: 'assets/images/calmingSound.png',
                        ),
                        SizedBox(height: 5),
                        _StressReliefActionTile(
                          label: 'Breathing Time',
                          iconAsset: 'assets/images/breathingTime.png',
                        ),
                        SizedBox(height: 5),
                        _StressReliefActionTile(
                          label: 'Gentle Focus',
                          iconAsset: 'assets/images/gentleFocus.png',
                        ),
                        SizedBox(height: 5),
                        _StressReliefActionTile(
                          label: 'Sleep sounds',
                          iconAsset: 'assets/images/groundingexercise.png',
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 0 * widthScale,
                    right: 0 * widthScale,
                    bottom: 0 * heightScale,
                    child: AppBottomNavBar(
                      activeTab: AppBottomTab.discover,
                      onTabSelected: (tab) {
                        switch (tab) {
                          case AppBottomTab.discover:
                            Get.off(() => const TabsRootView(
                                initialTab: AppBottomTab.discover));
                            break;
                          case AppBottomTab.calm:
                            Get.off(() =>
                                const TabsRootView(initialTab: AppBottomTab.calm));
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
                      backgroundAsset: 'assets/images/backAppbar.png',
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
  }
}

class _StressReliefActionTile extends StatelessWidget {
  const _StressReliefActionTile({
    required this.label,
    required this.iconAsset,
  });

  final String label;
  final String iconAsset;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 326,
      height: 100,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          image: const DecorationImage(
            image: AssetImage('assets/images/tileBck.png'),
            fit: BoxFit.fill,
          ),
        ),
        child: Align(
          alignment: const Alignment(0, -0.12),
          child: Row(
            children: [
              const SizedBox(width: 26),
              SizedBox(
                width: 37,
                height: 37,
                child: Image.asset(iconAsset, fit: BoxFit.contain),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF2B2254),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
