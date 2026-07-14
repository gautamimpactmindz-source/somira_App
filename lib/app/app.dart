import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'modules/onboarding/bindings/onboarding_binding.dart';
import 'modules/onboarding/views/onboarding_login_view.dart';
import 'modules/onboarding/views/onboarding_screen_1_view.dart';
import 'modules/onboarding/views/onboarding_screen_2_view.dart';
import 'modules/onboarding/views/onboarding_screen_3_view.dart';
import 'modules/onboarding/views/onboarding_screen_4_view.dart';
import 'modules/onboarding/views/onboarding_screen_5_view.dart';
import 'modules/onboarding/views/onboarding_screen_6_view.dart';
import 'modules/onboarding/views/onboarding_signup_view.dart';
import 'modules/calm/views/breathing_timer_view.dart';
import 'modules/calm/views/three_min_reset_view.dart';
import 'modules/home/views/deep_focus_view.dart';
import 'modules/home/views/restful_week_view.dart';
import 'modules/home/views/stress_relief_view.dart';
import 'modules/sleep/views/sleep_sound_selection_view.dart';
import 'modules/sleep/views/sleep_completion_view.dart';
import 'modules/sleep/views/sleep_space_selection_view.dart';
import 'modules/alarm/views/alarm_screen_view.dart';
import 'modules/subscription/views/subscription_plans_view.dart';
import 'modules/subscription/bindings/subscription_binding.dart';
import 'shared/routing/app_route_observer.dart';
import 'shared/widgets/app_bottom_nav_bar.dart';
import 'modules/tabs/views/tabs_root_view.dart';
import 'modules/morning/views/morning_full_view.dart';
import 'modules/morning/bindings/morning_full_binding.dart';
import 'modules/profile/bindings/edit_profile_binding.dart';
import 'modules/profile/bindings/profile_binding.dart';
import 'modules/profile/views/edit_profile_view.dart';
import 'modules/profile/views/help_support_view.dart';
import 'modules/profile/views/profile_view.dart';
import 'modules/sleep/bindings/sleep_binding.dart';
import 'modules/home/controllers/your_sounds_controller.dart';
import 'modules/morning/controllers/morning_controller.dart';
import 'modules/sleep/controllers/sleep_view_controller.dart';
import 'modules/calm/binding/calm_binding.dart';
import 'shared/widgets/dismiss_keyboard_on_tap.dart';
import 'shared/widgets/app_lifecycle_audio_guard.dart';

/// Tab the user was on under [TabsRootView], when still registered (else Discover).
AppBottomTab _activeTabFromTabsRootOrDiscover() {
  try {
    return Get.find<TabsRootController>().activeTab;
  } catch (_) {
    return AppBottomTab.discover;
  }
}

AppBottomTab _sourceTabFromRouteArgs(dynamic raw) {
  if (raw is AppBottomTab) return raw;
  if (raw is String) {
    switch (raw.toLowerCase()) {
      case 'discover':
        return AppBottomTab.discover;
      case 'calm':
        return AppBottomTab.calm;
      case 'sleep':
      case 'night':
        return AppBottomTab.sleep;
      case 'morning':
        return AppBottomTab.morning;
      case 'profile':
        return AppBottomTab.profile;
    }
  }
  if (raw is int &&
      raw >= 0 &&
      raw < AppBottomTab.values.length) {
    return AppBottomTab.values[raw];
  }
  return AppBottomTab.discover;
}

class AppRoutes {
  static const root = '/';
  static const onboardingScreen1 = '/onboarding-screen-1';
  static const onboardingScreen2 = '/onboarding-screen-2';
  static const onboardingScreen3 = '/onboarding-screen-3';
  static const onboardingScreen4 = '/onboarding-screen-4';
  static const onboardingScreen5 = '/onboarding-screen-5';
  static const onboardingScreen6 = '/onboarding-screen-6';
  static const subscriptionPlans = '/subscription-plans';
  static const home = '/home';
  static const calm = '/calm';
  static const onboardingSignup = '/onboarding-signup';
  static const onboardingLogin = '/onboarding-login';
  static const restfulWeek = '/restful-week';
  static const stressRelief = '/stress-relief';
  static const deepFocus = '/deep-focus';
  static const resetTimer = '/reset-timer';

  /// Journey id for Guided Journey → Breathing Timer (`getjourneyday/{id}`).
  static const guidedJourneyId = '69ce28af884a8425f7a4fafc';
  static const threeMinReset = '/three-min-reset';
  static const sleepSoundSelection = '/sleep-sound-selection';
  static const morningFullView = '/morning-full-view';
  static const sleepCompletion = '/sleep-completion';
  static const sleepSpaceSelection = '/sleep-space-selection';
  static const alarmScreen = '/alarm-screen';
  static const editProfile = '/edit-profile';
  static const profile = '/profile';
  static const helpSupport = '/help-support';
}

class OnboardingApp extends StatelessWidget {
  const OnboardingApp({super.key});

  @override
  Widget build(BuildContext context) {
    final isAndroid = defaultTargetPlatform == TargetPlatform.android;

    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorObservers: [appRouteObserver],
      title: 'Somira – Sleep Sounds & Calm',
      builder: (context, child) {
        return AppLifecycleAudioGuard(
          child: DismissKeyboardOnTap(
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
      theme: ThemeData(
        fontFamily: isAndroid ? 'Inter' : null,
      ),
      defaultTransition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 300),
      routingCallback: (routing) {
        SleepViewController.stopPlaybackOnRouteChange(routing);
        MorningController.stopPlaybackOnRouteChange(routing);
        YourSoundsController.stopPlaybackOnRouteChange(routing);
      },
      initialRoute: AppRoutes.onboardingScreen1,
      unknownRoute: GetPage(
        name: AppRoutes.onboardingScreen1,
        page: () => const OnboardingScreen1View(),
        binding: OnboardingBinding(),
      ),
      getPages: [
        GetPage(
          name: AppRoutes.root,
          page: () => const OnboardingScreen1View(),
          binding: OnboardingBinding(),
        ),
        GetPage(
          name: AppRoutes.onboardingScreen1,
          page: () => const OnboardingScreen1View(),
          binding: OnboardingBinding(),
        ),
        GetPage(
          name: AppRoutes.onboardingScreen2,
          page: () => const OnboardingScreen2View(),
          binding: OnboardingBinding(),
        ),
        GetPage(
          name: AppRoutes.onboardingScreen3,
          page: () => const OnboardingScreen3View(),
          binding: OnboardingBinding(),
        ),
        GetPage(
          name: AppRoutes.onboardingScreen4,
          page: () => const OnboardingScreen4View(),
          binding: OnboardingBinding(),
        ),
        GetPage(
          name: AppRoutes.onboardingScreen5,
          page: () => const OnboardingScreen5View(),
          binding: OnboardingBinding(),
        ),
        GetPage(
          name: AppRoutes.onboardingScreen6,
          page: () => const OnboardingScreen6View(),
          binding: OnboardingBinding(),
        ),
        GetPage(
          name: AppRoutes.subscriptionPlans,
          page: () => const SubscriptionPlansView(),
          binding: SubscriptionBinding(),
        ),
        GetPage(
          name: AppRoutes.home,
          page: () => const TabsRootView(initialTab: AppBottomTab.discover),
        ),
        GetPage(
          name: AppRoutes.calm,
          page: () => const TabsRootView(initialTab: AppBottomTab.calm),
          binding: CalmBinding(),
        ),
        GetPage(
          name: AppRoutes.restfulWeek,
          page: () {
            final args = Get.arguments;
            var featureId = '';
            var title = 'Featured';
            var sourceTab = AppBottomTab.discover;
            if (args is Map) {
              featureId = (args['featureId'] ?? '').toString();
              title = (args['title'] ?? title).toString();
              sourceTab = _sourceTabFromRouteArgs(args['sourceTab']);
            } else if (args is String) {
              featureId = args;
            }
            return RestfulWeekView(
              featureId: featureId,
              screenTitle: title,
              sourceTab: sourceTab,
            );
          },
        ),
        GetPage(
          name: AppRoutes.stressRelief,
          page: () => const StressReliefView(),
        ),
        GetPage(
          name: AppRoutes.deepFocus,
          page: () => const DeepFocusView(),
        ),
        GetPage(
          name: AppRoutes.resetTimer,
          page: () {
            final args = Get.arguments;
            String? journeyId;
            String? backgroundAsset;
            String? sphereAsset;
            LinearGradient? backgroundOverlayGradient;
            var isHomeGuidedJourney = false;
            var activeTab = _activeTabFromTabsRootOrDiscover();
            if (args is Map) {
              final j = args['journeyId'];
              if (j != null) {
                journeyId = j.toString();
              }
              isHomeGuidedJourney = args['isHomeGuidedJourney'] == true;
              if (args['activeTab'] != null) {
                activeTab = _sourceTabFromRouteArgs(args['activeTab']);
              }
              final bg = args['backgroundAsset'];
              if (bg != null) {
                backgroundAsset = bg.toString();
              }
              final orb = args['sphereAsset'];
              if (orb != null) {
                sphereAsset = orb.toString();
              }
              final og = args['backgroundOverlayGradient'];
              if (og is LinearGradient) {
                backgroundOverlayGradient = og;
              }
            } else if (args is String) {
              journeyId = args;
            }
            return BreathingTimerView(
              journeyId: journeyId,
              isHomeGuidedJourney: isHomeGuidedJourney,
              activeTab: activeTab,
              backgroundAsset: backgroundAsset,
              backgroundOverlayGradient: backgroundOverlayGradient,
              sphereAsset: sphereAsset,
            );
          },
        ),
        GetPage(
          name: AppRoutes.threeMinReset,
          page: () => const ThreeMinResetView(),
        ),
        GetPage(
          name: AppRoutes.sleepSoundSelection,
          page: () => const SleepSoundSelectionView(),
          binding: SleepBinding(),
        ),
        GetPage(
          name: AppRoutes.sleepCompletion,
          page: () => const SleepCompletionView(),
        ),
        GetPage(
          name: AppRoutes.sleepSpaceSelection,
          page: () => const SleepSpaceSelectionView(),
          binding: SleepBinding(),
        ),
        GetPage(
          name: AppRoutes.alarmScreen,
          page: () => const AlarmScreenView(),
        ),
        GetPage(
          name: AppRoutes.morningFullView,
          page: () => const MorningFullView(),
          binding: MorningFullBinding(),
        ),
        GetPage(
          name: AppRoutes.editProfile,
          page: () => const EditProfileView(),
          binding: EditProfileBinding(),
        ),
        GetPage(
          name: AppRoutes.onboardingSignup,
          page: () => const OnboardingSignupView(),
          binding: OnboardingBinding(),
        ),
        GetPage(
          name: AppRoutes.onboardingLogin,
          page: () => const OnboardingLoginView(),
          binding: OnboardingBinding(),
        ),
        GetPage(
          name: AppRoutes.profile,
          page: () => const ProfileView(),
          binding: ProfileBinding(),
        ),
        GetPage(
          name: AppRoutes.helpSupport,
          page: () => const HelpSupportView(),
        ),
      ],
    );
  }
}
