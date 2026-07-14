import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../auth/auth_storage.dart';
import '../config/api_config.dart';
import '../controllers/playback_access_controller.dart';
import 'freemium_paywall_service.dart';

class PlaybackAccessService {
  PlaybackAccessService._();

  static final PlaybackAccessService instance = PlaybackAccessService._();

  static const _getPlaybackUrl = '${ApiConfig.apiBaseUrl}/user/get_playback';
  static const _updatePlaybackUrl =
      '${ApiConfig.apiBaseUrl}/user/update_playback';

  /// Syncs playback gate from the server. Called on startup and after login.
  Future<void> syncPlaybackStatus() async {
    final token = AuthStorage.instance.accessToken?.trim();
    if (token == null || token.isEmpty) return;

    try {
      final response = await http
          .get(
            Uri.parse(_getPlaybackUrl),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode < 200 || response.statusCode >= 300) return;

      final restricted = _isRestrictedFromBody(response.body);
      if (restricted == null) return;

      await AuthStorage.instance.setPlaybackRestricted(restricted);
      _notifyPlaybackStateChanged();
    } catch (_) {
      // Keep cached playback state on failure.
    }
  }

  /// Called when the user fully completes any journey or ritual.
  Future<bool> reportJourneyOrRitualCompleted() async {
    final auth = AuthStorage.instance;
    if (!auth.isLoggedIn) return false;
    if (auth.isSubscribed) return false;
    if (auth.isPlaybackRestricted) return false;

    final token = auth.accessToken?.trim();
    if (token == null || token.isEmpty) return false;

    try {
      final response = await http
          .post(
            Uri.parse(_updatePlaybackUrl),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return false;
      }

      await auth.setPlaybackRestricted(true);
      _notifyPlaybackStateChanged();
      FreemiumPaywallService.showSubscribePromptDialog();
      return true;
    } catch (_) {
      return false;
    }
  }

  static void showPostCompletionSubscriptionPopup() {
    FreemiumPaywallService.showSubscribePromptDialog();
  }

  void _notifyPlaybackStateChanged() {
    if (Get.isRegistered<PlaybackAccessController>()) {
      Get.find<PlaybackAccessController>().update();
    }
  }

  bool? _isRestrictedFromBody(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return null;
      final status = decoded['status'];
      if (status is bool) return !status;
      if (status is num) return status == 0;
      if (status is String) {
        final normalized = status.trim().toLowerCase();
        if (normalized == 'true' || normalized == '1') return false;
        if (normalized == 'false' || normalized == '0') return true;
      }
    } catch (_) {}
    return null;
  }
}
