import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Space occupied by the system navigation / gesture bar.
/// Returns [0] when the device has no on-screen bottom bar (no layout shift).
double systemBottomInset(BuildContext context) {
  return MediaQuery.viewPaddingOf(context).bottom;
}

/// Visual height of [AppBottomNavBar] (top margin + bar).
const double kAppBottomNavBarHeight = 112;

const double kAppBottomNavBarTopMargin = 16;

const double kAppBottomNavBarTotalExtent =
    kAppBottomNavBarHeight + kAppBottomNavBarTopMargin;

/// On gesture-nav devices, this fraction of the tab bar sits under the system bar.
const double kAppBottomNavBarGestureOverlapFraction = 0.3;

/// Android: only 10% of the tab bar sits behind the native navigation bar.
const double kAppBottomNavBarAndroidGestureOverlapFraction = 0.1;

double _gestureOverlapFraction() {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return kAppBottomNavBarAndroidGestureOverlapFraction;
  }
  return kAppBottomNavBarGestureOverlapFraction;
}

/// Bottom padding for the custom tab bar.
/// Full lift when there is no gesture bar; otherwise most of the bar stays visible.
double appBottomNavBarBottomPadding(BuildContext context) {
  final inset = systemBottomInset(context);
  if (inset <= 0) return 0;

  final overlap = kAppBottomNavBarTotalExtent * _gestureOverlapFraction();
  return (inset - overlap).clamp(0.0, double.infinity);
}

/// Scroll / stack reserve so content clears the visible part of the tab bar.
double appBottomNavBarContentReserve(BuildContext context) {
  final inset = systemBottomInset(context);
  if (inset <= 0) return kAppBottomNavBarTotalExtent;

  final visibleFraction = 1 - _gestureOverlapFraction();
  return inset + kAppBottomNavBarTotalExtent * visibleFraction;
}
