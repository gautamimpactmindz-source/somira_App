import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../shared/theme/app_colors.dart';

import '../../../shared/theme/app_tab_flow_theme.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../../../shared/widgets/calm_flow_pop_scope.dart';
import '../../../shared/routing/app_route_observer.dart';
import '../../../shared/widgets/custom_top_app_bar.dart';
import '../../tabs/views/tabs_root_view.dart';
import '../controllers/three_min_reset_controller.dart';

class ThreeMinResetView extends StatelessWidget {
  const ThreeMinResetView({
    super.key,
    this.backgroundAsset = 'assets/images/homeBCK.png',
    this.activeTab = AppBottomTab.discover,
    this.flowId,
  });

  final String backgroundAsset;
  final AppBottomTab activeTab;
  final String? flowId;

  @override
  Widget build(BuildContext context) {
    final tab = activeTab;
    final contentColor = tab.flowPrimaryTextColor;

    return GetBuilder<ThreeMinResetController>(
      init: ThreeMinResetController(activeTab: activeTab, flowId: flowId),
      global: false,
  dispose: (state) async {
  final controller = state.controller;
  if (controller != null) {
    await controller.stopAndDispose();
  }
},
      builder: (controller) => CalmFlowPopScope(
        onExit: () async {
          await controller.prepareForExit();
          Get.back<void>();
        },
        child: _ThreeMinResetRouteScope(
        controller: controller,
        child: Scaffold(
        body: AppBackground.custom(
          backgroundAsset: backgroundAsset,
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
                        title: '3 min reset',
                        onBackPressed: () => unawaited(
                          CalmFlowPopScope.runExit(() async {
                            await controller.prepareForExit();
                            Get.back<void>();
                          }),
                        ),
                      titleColor: activeTab == AppBottomTab.discover ? AppColors.textPrimary : Colors.white,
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
  top: 179 * heightScale,
  left: 0,
  right: 0,
  child: AnimatedSlide(
    duration: const Duration(milliseconds: 600),
    curve: Curves.easeInOut,
    offset: controller.isPlaying
        ? const Offset(0, -0.2)
        : Offset.zero,
    child: AnimatedOpacity(
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOut,
      opacity: controller.isPlaying ? 0.0 : 1.0,
      child: Column(
        children: [
          Text(
            '3 min reset',
            style: TextStyle(
              fontSize: 28 * widthScale,
              fontWeight: FontWeight.w600,
              color: contentColor,
            ),
          ),
          SizedBox(height: 8 * heightScale),
          Text(
            'Quickly reset and relax',
            style: TextStyle(
              fontSize: 18 * widthScale,
              fontWeight: FontWeight.w400,
              color: contentColor,
            ),
          ),
        ],
      ),
    ),
  ),
),
                    Positioned(
                      top: 286 * heightScale,
                      left: (constraints.maxWidth - (261 * widthScale)) / 2 -
                          (2 * widthScale),
                      child: SizedBox(
                        width: 261 * widthScale,
                        height: 146 * heightScale,
                        child: Image.asset(
                          'assets/images/sound_wave_animation.gif',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 598 * heightScale,
                      left: (constraints.maxWidth - (220 * widthScale)) / 2 -
                          (0.5 * widthScale),
                      child: _BeginButton(
                        widthScale: widthScale,
                        heightScale: heightScale,
                        labelColor: contentColor,
                        controller: controller,
                      ),
                    ),
                    Positioned(
                      left: 0 * widthScale,
                      right: 0 * widthScale,
                      bottom: 0 * heightScale,
                      child: AppBottomNavBar(
                        activeTab: tab,
                        onTabSelected: (t) async {
                          await controller.prepareForExit();
                          switch (t) {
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
      ),
      ),
    );
  }
}

/// Cancels the 3-minute timer when another route covers this screen.
class _ThreeMinResetRouteScope extends StatefulWidget {
  const _ThreeMinResetRouteScope({
    required this.controller,
    required this.child,
  });

  final ThreeMinResetController controller;
  final Widget child;

  @override
  State<_ThreeMinResetRouteScope> createState() =>
      _ThreeMinResetRouteScopeState();
}

class _ThreeMinResetRouteScopeState extends State<_ThreeMinResetRouteScope>
    with RouteAware {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPushNext() {
    widget.controller.onScreenObscured();
  }

  @override
  void didPop() {
    widget.controller.onScreenObscured();
  }

  @override
  void didPopNext() {
    widget.controller.onScreenVisible();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _BeginButton extends StatelessWidget {
  const _BeginButton({
    required this.widthScale,
    required this.heightScale,
    required this.labelColor,
    required this.controller,
  });

  final double widthScale;
  final double heightScale;
  final Color labelColor;
  final ThreeMinResetController controller;

  @override
  Widget build(BuildContext context) {
    final loading = controller.loading || controller.preparingPlayback;
    final err = controller.error;

    final String label;
    if (loading) {
      label = 'Loading…';
    } else if (err != null) {
      label = 'Retry';
    } else if (controller.isPlaying) {
      label = 'Pause';
    } else {
      label = 'Begin';
    }

    final canTap = !loading &&
        (err != null || controller.item != null || controller.isPlaying);

    final radius = 22 * widthScale;

    return Opacity(
      opacity: loading ? 0.75 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: canTap
              ? () {
                  if (err != null) {
                    unawaited(controller.retry());
                  } else {
                    unawaited(controller.beginOrStop());
                  }
                }
              : null,
          borderRadius: BorderRadius.circular(radius),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: SizedBox(
              width: 220 * widthScale,
              height: 50 * heightScale,
              child: Stack(
                alignment: const Alignment(0, -0.2),
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      'assets/images/whiteButton.png',
                      fit: BoxFit.fill,
                    ),
                  ),
                  if (loading)
                    SizedBox(
                      width: 22 * widthScale,
                      height: 22 * widthScale,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: labelColor,
                      ),
                    )
                  else
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 15 * widthScale,
                        fontWeight: FontWeight.w600,
                        color: labelColor,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
