import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:get/get.dart';

import '../../app.dart';
import '../../modules/onboarding/views/widgets/free_trial_reminder_dialog.dart';
import '../auth/auth_storage.dart';
import 'playback_access_gate.dart';

/// Paywall prompts for logged-in, non-subscribed users in freemium mode.
class FreemiumPaywallService {
  FreemiumPaywallService._();

  static bool _exitSessionPromptShown = false;
  static bool _dailyPromptScheduled = false;
  static bool _suppressNextAppOpenPaywall = false;

  /// Skips the next [maybeShowDailyPaywallOnAppOpen] prompt (e.g. after onboarding).
  static void suppressNextAppOpenPaywall() {
    _suppressNextAppOpenPaywall = true;
  }

  static bool get shouldPrompt => PlaybackAccessGate.shouldApplyFreemiumLocks;

  /// Trigger A — user tapped locked premium content.
  static void showLockedContentPaywall() {
    if (!PlaybackAccessGate.shouldShowContentLocks) return;
    if (Get.currentRoute == AppRoutes.subscriptionPlans) return;
    Get.toNamed(AppRoutes.subscriptionPlans);
  }

  /// Trigger B — user opens the app on a new calendar day.
  static Future<void> maybeShowDailyPaywallOnAppOpen() async {
    final suppress = _suppressNextAppOpenPaywall;
    if (suppress) {
      _suppressNextAppOpenPaywall = false;
    }

    if (!shouldPrompt) return;
    if (_dailyPromptScheduled) return;

    final auth = AuthStorage.instance;
    final today = _todayKey();
    final lastOpen = auth.lastAppOpenDate?.trim();
    await auth.setLastAppOpenDate(today);

    if (lastOpen == null || lastOpen.isEmpty || lastOpen == today) return;
    if (auth.lastFreemiumPaywallPromptDate == today) return;
    if (suppress) return;

    _dailyPromptScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _dailyPromptScheduled = false;
      if (!shouldPrompt) return;
      if (auth.lastFreemiumPaywallPromptDate == _todayKey()) return;
      _showSubscribeDialog();
      unawaited(auth.setLastFreemiumPaywallPromptDate(_todayKey()));
    });
  }

  /// Trigger C (optional) — user exits a calm/session screen.
  static void maybeShowExitSessionPaywall() {
    if (!shouldPrompt) return;
    if (_exitSessionPromptShown) return;
    _exitSessionPromptShown = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!shouldPrompt) return;
      _showSubscribeDialog();
      unawaited(
        AuthStorage.instance.setLastFreemiumPaywallPromptDate(_todayKey()),
      );
    });
  }

  /// After journey/ritual completion or other subscription pitch.
  static void showSubscribePromptDialog() {
    final auth = AuthStorage.instance;
    if (!auth.isLoggedIn) return;
    if (auth.isSubscribed) return;
    if (auth.isTrialActive || auth.trialRemainingDays > 0) return;
    _showSubscribeDialog();
    unawaited(
      AuthStorage.instance.setLastFreemiumPaywallPromptDate(_todayKey()),
    );
  }

  static void _showSubscribeDialog() {
    if (Get.isDialogOpen == true) return;
    showFreeTrialReminderDialog(
      isNight: false,
      kind: FreeTrialReminderKind.subscribePrompt,
      onContinue: () {},
      onSubscribe: () {
        if (Get.currentRoute != AppRoutes.subscriptionPlans) {
          Get.toNamed(AppRoutes.subscriptionPlans);
        }
      },
    );
  }

  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }
}
