import 'package:get_storage/get_storage.dart';

/// Persists API auth token after login/signup for authenticated requests.
class AuthStorage {
  AuthStorage._();

  static final AuthStorage instance = AuthStorage._();

  static const _tokenKey = 'access_token';
  static const _onboardingScreen6ShownKey = 'onboarding_screen6_shown_once';
  static const _isSubscribedKey = 'is_subscribed';
  static const _trialActiveKey = 'trial_is_active';
  static const _trialTotalDaysKey = 'trial_total_days';
  static const _trialUsedDaysKey = 'trial_used_days';
  static const _trialRemainingDaysKey = 'trial_remaining_days';
  static const _usagePlayedSleepKey = 'usage_played_sleep_sound';
  static const _usagePlayedMorningKey = 'usage_played_morning_sound';
  static const _usagePlayedDiscoverKey = 'usage_played_discover_sound';
  static const _usageAlarmSetKey = 'usage_alarm_set_once';
  static const _playbackRestrictedKey = 'playback_restricted';
  static const _lastAppOpenDateKey = 'last_app_open_date';
  static const _lastFreemiumPaywallDateKey = 'last_freemium_paywall_date';

  final GetStorage _box = GetStorage();

  bool get isLoggedIn {
    final token = accessToken?.trim();
    return token != null && token.isNotEmpty;
  }

  String? get accessToken {
    final v = _box.read(_tokenKey);
    if (v == null) return null;
    if (v is String) {
      final t = v.trim();
      return t.isEmpty ? null : t;
    }
    final t = v.toString().trim();
    return t.isEmpty ? null : t;
  }

  Future<void> setAccessToken(String? token) async {
    if (token == null || token.trim().isEmpty) {
      await _box.remove(_tokenKey);
    } else {
      await _box.write(_tokenKey, token.trim());
    }
  }

  bool get isSubscribed => _box.read(_isSubscribedKey) == true;

  Future<void> setIsSubscribed(bool value) async {
    await _box.write(_isSubscribedKey, value);
    if (value) {
      await clearUsageLimits();
    }
  }

  bool get isTrialActive => _box.read(_trialActiveKey) == true;
  int get trialTotalDays => (_box.read(_trialTotalDaysKey) as int?) ?? 0;
  int get trialUsedDays => (_box.read(_trialUsedDaysKey) as int?) ?? 0;
  int get trialRemainingDays => (_box.read(_trialRemainingDaysKey) as int?) ?? 0;

  Future<void> setTrialInfo({
    required bool isTrialActive,
    required int totalDays,
    required int usedDays,
    required int remainingDays,
  }) async {
    await _box.write(_trialActiveKey, isTrialActive);
    await _box.write(_trialTotalDaysKey, totalDays);
    await _box.write(_trialUsedDaysKey, usedDays);
    await _box.write(_trialRemainingDaysKey, remainingDays);
    if (isSubscribed || isTrialActive || remainingDays > 0) {
      await clearUsageLimits();
    }
  }

  bool get isSubscriptionRestricted {
    if (isSubscribed) return false;
    if (isTrialActive) return false;
    if (trialRemainingDays > 0) return false;
    return trialTotalDays > 0 && trialUsedDays >= trialTotalDays;
  }

  /// When true, user has completed a journey/ritual and freemium locks apply.
  bool get isPlaybackRestricted => _box.read(_playbackRestrictedKey) == true;

  Future<void> setPlaybackRestricted(bool value) async {
    if (value) {
      await _box.write(_playbackRestrictedKey, true);
    } else {
      await _box.remove(_playbackRestrictedKey);
    }
  }

  String? get lastAppOpenDate => _box.read(_lastAppOpenDateKey) as String?;

  Future<void> setLastAppOpenDate(String yyyyMmDd) async {
    await _box.write(_lastAppOpenDateKey, yyyyMmDd);
  }

  String? get lastFreemiumPaywallPromptDate =>
      _box.read(_lastFreemiumPaywallDateKey) as String?;

  Future<void> setLastFreemiumPaywallPromptDate(String yyyyMmDd) async {
    await _box.write(_lastFreemiumPaywallDateKey, yyyyMmDd);
  }

  bool hasUsedTabSound(String tabKey) {
    switch (tabKey) {
      case 'sleep':
        return _box.read(_usagePlayedSleepKey) == true;
      case 'morning':
        return _box.read(_usagePlayedMorningKey) == true;
      case 'discover':
        return _box.read(_usagePlayedDiscoverKey) == true;
      default:
        return false;
    }
  }

  Future<void> markTabSoundUsed(String tabKey) async {
    switch (tabKey) {
      case 'sleep':
        await _box.write(_usagePlayedSleepKey, true);
        return;
      case 'morning':
        await _box.write(_usagePlayedMorningKey, true);
        return;
      case 'discover':
        await _box.write(_usagePlayedDiscoverKey, true);
        return;
    }
  }

  bool get hasSetAlarmOnce => _box.read(_usageAlarmSetKey) == true;

  Future<void> markAlarmSetOnce() async {
    await _box.write(_usageAlarmSetKey, true);
  }

  Future<void> clearUsageLimits() async {
    await _box.remove(_usagePlayedSleepKey);
    await _box.remove(_usagePlayedMorningKey);
    await _box.remove(_usagePlayedDiscoverKey);
    await _box.remove(_usageAlarmSetKey);
  }

  bool get hasShownOnboardingScreen6Once =>
      _box.read(_onboardingScreen6ShownKey) == true;

  Future<void> setOnboardingScreen6ShownOnce(bool value) async {
    await _box.write(_onboardingScreen6ShownKey, value);
  }

  Future<void> clear() async {
    await _box.remove(_tokenKey);
    await _box.remove(_onboardingScreen6ShownKey);
    await _box.remove(_isSubscribedKey);
    await _box.remove(_trialActiveKey);
    await _box.remove(_trialTotalDaysKey);
    await _box.remove(_trialUsedDaysKey);
    await _box.remove(_trialRemainingDaysKey);
    await _box.remove(_playbackRestrictedKey);
    await _box.remove(_lastAppOpenDateKey);
    await _box.remove(_lastFreemiumPaywallDateKey);
    await clearUsageLimits();
  }
}
