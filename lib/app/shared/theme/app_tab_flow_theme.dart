import 'package:flutter/material.dart';

import '../widgets/app_bottom_nav_bar.dart';
import 'app_colors.dart';

/// Background, typography, and nav chrome for detail screens opened from a tab context.
extension AppTabFlowTheme on AppBottomTab {
  String get flowScreenBackgroundAsset {
    switch (this) {
      case AppBottomTab.discover:
      case AppBottomTab.profile:
        return 'assets/images/homeBCK.png';
      case AppBottomTab.calm:
        return 'assets/images/calmBck.png';
      case AppBottomTab.sleep:
        return 'assets/images/nightbck.png';
      case AppBottomTab.morning:
        return 'assets/images/morningBck.png';
    }
  }

  Color get flowPrimaryTextColor {
    switch (this) {
      case AppBottomTab.discover:
      case AppBottomTab.profile:
        return AppColors.subscriptionTextPrimary;
      case AppBottomTab.calm:
        return const Color(0xFF5C64A6);
      case AppBottomTab.sleep:
        return Colors.white;
      case AppBottomTab.morning:
        return const Color(0xFF474094);
    }
  }

  Color get flowAppBarTitleColor {
    switch (this) {
      case AppBottomTab.sleep:
        return Colors.white;
      default:
        return const Color(0xFF514A97);
    }
  }

  Color get flowAppBarBackIconColor {
    switch (this) {
      case AppBottomTab.sleep:
        return Colors.white;
      default:
        return const Color(0xFF7168B5);
    }
  }

  /// Bottom bar image on full-screen flows (keep in sync with [TabsRootView]).
  String get flowDetailNavBarAsset {
    switch (this) {
      case AppBottomTab.sleep:
        return 'assets/images/bbN.png';
      case AppBottomTab.morning:
        return 'assets/images/mBck.png';
      case AppBottomTab.calm:
        return 'assets/images/mtabback.png';
      case AppBottomTab.discover:
      case AppBottomTab.profile:
        return 'assets/images/backAppbar.png';
    }
  }

  Color get flowSliderAccent {
    switch (this) {
      case AppBottomTab.sleep:
        return const Color(0xFFB8A5F0);
      default:
        return const Color(0xFF5C64A6);
    }
  }

  /// Sphere on [BreathingTimerView] — match each tab’s home / flow art.
  String get flowBreathingSphereAsset {
    switch (this) {
      case AppBottomTab.calm:
        return 'assets/images/sphereCalm.png';
      case AppBottomTab.sleep:
        return 'assets/images/nightSphere.png';
      case AppBottomTab.morning:
      case AppBottomTab.discover:
      case AppBottomTab.profile:
        return 'assets/images/morningSphere.png';
    }
  }

  LinearGradient? get flowBreathingTimerOverlay {
    switch (this) {
      case AppBottomTab.sleep:
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x22000000),
            Color(0x44000000),
          ],
        );
      default:
        return null;
    }
  }
}
