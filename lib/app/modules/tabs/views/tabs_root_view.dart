import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/auth/profile_session.dart';
import '../../../shared/routing/app_route_observer.dart';
import '../../../shared/services/audio_playback_feedback.dart';
import '../../../shared/services/freemium_paywall_service.dart';
import '../../../shared/services/playback_access_service.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';

import '../../sleep/controllers/sleep_tab_gate_controller.dart';
import '../../sleep/controllers/sleep_view_controller.dart';
import '../../calm/views/calm_view.dart';
import '../../home/views/home_view.dart';
import '../../home/controllers/your_sounds_controller.dart';
import '../../morning/controllers/morning_controller.dart';
import '../../morning/views/morning_view.dart';
import '../../profile/views/profile_view.dart';
import '../../sleep/views/sleep_tab_content_view.dart';

class TabsRootController extends GetxController {
  TabsRootController(this.initialTab, {bool autoStartMorningFlow = false})
    : _autoStartMorningFlow = autoStartMorningFlow;
  final AppBottomTab initialTab;
  late AppBottomTab activeTab;
  bool _autoStartMorningFlow;

  @override
  void onInit() {
    activeTab = initialTab;
    super.onInit();
  }

  void onTabSelected(AppBottomTab tab) {
    if (tab == activeTab) return;
    if (activeTab == AppBottomTab.sleep && tab != AppBottomTab.sleep) {
      if (Get.isRegistered<SleepViewController>()) {
        unawaited(Get.find<SleepViewController>().stopSleepForNavigation());
      }
    }
    if (activeTab == AppBottomTab.morning && tab != AppBottomTab.morning) {
      if (Get.isRegistered<MorningController>()) {
        unawaited(Get.find<MorningController>().stopMorningForNavigation());
      }
    }
    if (activeTab == AppBottomTab.discover && tab != AppBottomTab.discover) {
      if (Get.isRegistered<YourSoundsController>()) {
        unawaited(Get.find<YourSoundsController>().stopForNavigation());
      }
    }
    activeTab = tab;
    if (tab == AppBottomTab.calm) {
      AudioPlaybackFeedback.dismissIfOpen();
    }
    update();
  }

  bool consumeMorningAutoStartFlag() {
    final shouldStart = _autoStartMorningFlow;
    _autoStartMorningFlow = false;
    return shouldStart;
  }
}

class TabsRootView extends StatefulWidget {
  const TabsRootView({
    super.key,
    this.initialTab = AppBottomTab.discover,
    this.autoStartMorningFlow = false,
  });

  final AppBottomTab initialTab;
  final bool autoStartMorningFlow;

  @override
  State<TabsRootView> createState() => _TabsRootViewState();
}

class _TabsRootViewState extends State<TabsRootView> with RouteAware {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_syncFreemiumStateAndMaybePrompt());
    });
  }

  Future<void> _syncFreemiumStateAndMaybePrompt() async {
    await PlaybackAccessService.instance.syncPlaybackStatus();
    await FreemiumPaywallService.maybeShowDailyPaywallOnAppOpen();
  }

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
  void didPopNext() {
    if (!Get.isRegistered<TabsRootController>()) return;
    if (Get.find<TabsRootController>().activeTab == AppBottomTab.calm) {
      AudioPlaybackFeedback.dismissIfOpen();
    }
  }

  @override
  Widget build(BuildContext context) {
    ensureProfileControllerIfLoggedIn();
    return GetBuilder<TabsRootController>(
      init: TabsRootController(
        widget.initialTab,
        autoStartMorningFlow: widget.autoStartMorningFlow,
      ),
      global: false,
      builder: (controller) => LayoutBuilder(
        builder: (context, constraints) {
          final widthScale = constraints.maxWidth / 375.0;
          final heightScale = constraints.maxHeight / 812.0;
          final tab = controller.activeTab;
          final isCalm = tab == AppBottomTab.calm;
          final isSleep = tab == AppBottomTab.sleep;
          final isMorning = tab == AppBottomTab.morning;

          return Scaffold(
            body: Stack(
              children: [
                IndexedStack(
                  index: 0,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 500),
                      switchInCurve: Curves.easeInOut,
                      switchOutCurve: Curves.easeInOut,
                      transitionBuilder: (child, animation) {
                        return FadeTransition(opacity: animation, child: child);
                      },
                      child: KeyedSubtree(
                        key: ValueKey(tab),
                        child: () {
                          switch (tab) {
                            case AppBottomTab.discover:
                              return const HomeView();
                            case AppBottomTab.calm:
                              return  CalmView();
                            case AppBottomTab.sleep:
                              return const SleepTabContentView();
                            case AppBottomTab.morning:
                              return MorningView(
                                autoStartFlow:
                                    controller.consumeMorningAutoStartFlag(),
                              );
                            case AppBottomTab.profile:
                              return const ProfileView();
                          }
                        }(),
                      ),
                    ),
                  ],
                ),
                Positioned(
                  left: 0 * widthScale,
                  right: 0 * widthScale,
                  bottom: 0 * heightScale,
                  child: _TabsBottomNavBar(
                    tab: tab,
                    isSleep: isSleep,
                    isCalm: isCalm,
                    isMorning: isMorning,
                    widthScale: widthScale,
                    heightScale: heightScale,
                    onTabSelected: controller.onTabSelected,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TabsBottomNavBar extends StatelessWidget {
  const _TabsBottomNavBar({
    required this.tab,
    required this.isSleep,
    required this.isCalm,
    required this.isMorning,
    required this.widthScale,
    required this.heightScale,
    required this.onTabSelected,
  });

  final AppBottomTab tab;
  final bool isSleep;
  final bool isCalm;
  final bool isMorning;
  final double widthScale;
  final double heightScale;
  final void Function(AppBottomTab tab) onTabSelected;

  static const _sleepJourneyCompleteNav =
      'assets/images/nightTabBck.png';

  static const _sleepDefaultNav =
      'assets/images/nightTabBck.png';

  String _backgroundAsset(SleepTabGateController? gate) {
    if (isSleep) {
      if (gate != null &&
          !gate.checkingSevenNights &&
          gate.sevenNightsComplete) {
        return _sleepJourneyCompleteNav;
      }

      return _sleepDefaultNav;
    }

    if (isMorning) {
      return 'assets/images/mBck.png';
    }

    if (isCalm) {
      return 'assets/images/mtabback.png';
    }

    return 'assets/images/backAppbar.png';
  }

  @override
  Widget build(BuildContext context) {
    if (isSleep && Get.isRegistered<SleepTabGateController>()) {
      return GetBuilder<SleepTabGateController>(
        builder: (gate) {
          return AppBottomNavBar(
            activeTab: tab,
            onTabSelected: onTabSelected,
            widthScale: widthScale,
            heightScale: heightScale,
            backgroundAsset: _backgroundAsset(gate),
            backgroundColor: null,
          );
        },
      );
    }

    return AppBottomNavBar(
      activeTab: tab,
      onTabSelected: onTabSelected,
      widthScale: widthScale,
      heightScale: heightScale,
      backgroundAsset: _backgroundAsset(null),
      backgroundColor: null,
    );
  }
}

