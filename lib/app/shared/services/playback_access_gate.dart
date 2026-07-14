import 'package:flutter/material.dart';

import '../auth/auth_storage.dart';
import 'freemium_paywall_service.dart';
import 'playback_content_access.dart';

/// Guest + logged-in freemium lock rules.
class PlaybackAccessGate {
  PlaybackAccessGate._();

  /// True for subscribed users, active trial, or logged-in explore phase.
  static bool get hasFullAccess {
    final auth = AuthStorage.instance;
    if (!auth.isLoggedIn) return false;
    if (auth.isSubscribed) return true;
    if (auth.isTrialActive || auth.trialRemainingDays > 0) return true;
    return !auth.isPlaybackRestricted;
  }

  /// Guest browsing without an account.
  static bool get shouldApplyGuestLocks {
    return !AuthStorage.instance.isLoggedIn;
  }

  /// Logged-in user finished a journey/ritual and is in restricted freemium mode.
  static bool get shouldApplyFreemiumLocks {
    final auth = AuthStorage.instance;
    if (!auth.isLoggedIn) return false;
    if (auth.isSubscribed) return false;
    if (auth.isTrialActive || auth.trialRemainingDays > 0) return false;
    return auth.isPlaybackRestricted;
  }

  /// Whether lock badges apply and locked taps should open the paywall.
  static bool get shouldShowContentLocks {
    return shouldApplyGuestLocks || shouldApplyFreemiumLocks;
  }

  static bool isCalmFlowLocked(String title) {
    if (!shouldShowContentLocks) return false;
    return !PlaybackContentAccess.isFreeCalmFlowTitle(title);
  }

  static bool isSoundLocked(String? name) {
    if (!shouldShowContentLocks) return false;
    return !PlaybackContentAccess.isOceanSound(name);
  }

  static bool isHomeJourneyLocked() => shouldShowContentLocks;

  static bool isHomeFeatureLocked() => shouldShowContentLocks;

  static bool interceptIfLocked({
    required bool locked,
    required VoidCallback onAllowed,
  }) {
    if (!locked) {
      onAllowed();
      return false;
    }
    openPaywall();
    return true;
  }

  static void openPaywall() {
    FreemiumPaywallService.showLockedContentPaywall();
  }
}
