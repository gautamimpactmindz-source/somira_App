import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app.dart';
import '../../../shared/auth/auth_storage.dart';
import '../../../shared/services/playback_access_gate.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../../profile/controllers/profile_controller.dart';
import '../models/home_feature_item.dart';
import '../../../shared/widgets/glass_action_dialog.dart';

/// Matches [HomeView] background overlay for flows opened from Home.
const _kHomeBreathingTimerOverlay = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0x00C7BCFF), Color(0x00C7BCFF)],
);

class HomeController extends GetxController {
  bool isUserLoggedIn() {
    final token = AuthStorage.instance.accessToken?.trim();
    return token != null && token.isNotEmpty;
  }

  void showLoginRequiredPopup() {
    GlassActionDialog.show(
  title: 'Login Required',
  message:
      'Please login to start your journey.',
  primaryText: "Login",
  secondaryText: 'Exit',
  onPrimaryTap: () {
    Get.back<void>();
     Get.toNamed(AppRoutes.onboardingLogin);
  },
  onSecondaryTap: () {
     Get.back<void>();
     Get.back<void>();
  },
);
  }

  void onGetStartedTap(String journeyId) {
    PlaybackAccessGate.interceptIfLocked(
      locked: PlaybackAccessGate.isHomeJourneyLocked(),
      onAllowed: () {
        Get.toNamed(
          AppRoutes.resetTimer,
          arguments: <String, dynamic>{
            'journeyId': journeyId,
            'isHomeGuidedJourney': true,
            'activeTab': AppBottomTab.discover,
            'backgroundAsset': 'assets/images/homeBCK.png',
            'sphereAsset': 'assets/images/homeSphere.png',
            'backgroundOverlayGradient': _kHomeBreathingTimerOverlay,
          },
        );
      },
    );
  }

  String welcomeBackLine() {
    if (Get.isRegistered<ProfileController>()) {
      final pc = Get.find<ProfileController>();
      final name = pc.user?.name?.trim() ?? '';
      if (name.isNotEmpty) return 'Welcome back, $name';
    }
    return 'Welcome back';
  }

  List<HomeFeatureItem> rankHomeFeatureItems(List<HomeFeatureItem> items) {
    int rank(String title) {
      final t = title.toLowerCase();
      if (t.contains('restful')) return 0;
      if (t.contains('stress')) return 1;
      if (t.contains('deep focus') || t.contains('focus')) return 2;
      return 100;
    }

    final copy = List<HomeFeatureItem>.from(items);
    copy.sort((a, b) {
      final ra = rank(a.title);
      final rb = rank(b.title);
      if (ra != rb) return ra.compareTo(rb);
      return a.title.compareTo(b.title);
    });
    return copy;
  }

  String fallbackAssetForFeatureTitle(String title) {
    final t = title.toLowerCase();
    if (t.contains('restful')) return 'assets/images/restufulweek.png';
    if (t.contains('stress')) return 'assets/images/stressRelief.png';
    if (t.contains('deep focus') || t.contains('focus')) {
      return 'assets/images/deepFocus.png';
    }
    return 'assets/images/restufulweek.png';
  }
}
