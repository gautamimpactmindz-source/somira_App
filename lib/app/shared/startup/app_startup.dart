import 'dart:async';
import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../auth/auth_storage.dart';
import '../config/api_config.dart';
import '../controllers/playback_access_controller.dart';
import '../services/playback_access_service.dart';
import '../../modules/calm/services/calm_flow_service.dart';
import '../../modules/home/services/home_features_service.dart';
import '../../modules/home/services/home_journeys_service.dart';
import '../../modules/home/services/home_morning_audio_service.dart';
import '../../modules/onboarding/services/onboarding_goals_service.dart';
import '../../modules/sleep/services/night_audio_service.dart';

/// Cache warming and auth sync formerly run from the splash screen.
class AppStartup {
  AppStartup._();

  static const _userCheckUrl = '${ApiConfig.apiBaseUrl}/user/check';

  static void run() {
    if (!Get.isRegistered<PlaybackAccessController>()) {
      Get.put(PlaybackAccessController(), permanent: true);
    }
    OnboardingGoalsService.instance.warmCache();
    CalmFlowService.instance.warmCache();
    HomeFeaturesService.instance.warmCache();
    HomeJourneysService.instance.warmCache();
    HomeMorningAudioService.instance.warmCache();
    NightAudioService.instance.warmCache();
    unawaited(_syncSubscriptionAndTrialState());
    unawaited(PlaybackAccessService.instance.syncPlaybackStatus());
  }

  static Future<void> _syncSubscriptionAndTrialState() async {
    final token = AuthStorage.instance.accessToken?.trim();
    if (token == null || token.isEmpty) return;
    try {
      final response = await http
          .get(
            Uri.parse(_userCheckUrl),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode < 200 || response.statusCode >= 300) return;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return;
      if (decoded['status'] != true) return;
      final data = decoded['data'];
      if (data is! Map<String, dynamic>) return;

      final subscription = data['subscription'];
      if (subscription is Map<String, dynamic>) {
        final isSubscribed = _asBool(subscription['isSubscribed']);
        await AuthStorage.instance.setIsSubscribed(isSubscribed);
      }

      final trial = data['trial'];
      if (trial is Map<String, dynamic>) {
        await AuthStorage.instance.setTrialInfo(
          isTrialActive: _asBool(trial['isTrialActive']),
          totalDays: _asInt(trial['totalDays']),
          usedDays: _asInt(trial['usedDays']),
          remainingDays: _asInt(trial['remainingDays']),
        );
      }
    } catch (_) {
      // Silent failure: keep locally cached auth/trial state.
    }
  }

  static bool _asBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final v = value.trim().toLowerCase();
      if (v == 'true' || v == '1') return true;
      if (v == 'false' || v == '0') return false;
    }
    return false;
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
