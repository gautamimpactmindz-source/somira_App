import 'dart:async';

import 'package:get/get.dart';

import '../../../app.dart';
import '../../../shared/auth/auth_storage.dart';
import '../../calm/services/journey_progress_service.dart';
import '../../home/services/home_journeys_service.dart';

/// Uses `startjourney` → `data.is_completed` / `data.is_complete` only: `true`
/// shows [SleepCompletionView], otherwise [SleepView].
class SleepTabGateController extends GetxController {
  bool checkingSevenNights = true;
  bool sevenNightsComplete = false;
  bool _refreshInFlight = false;

  @override
  void onInit() {
    super.onInit();
    unawaited(_refreshSevenNightsCompletion());
  }

  Future<void> _refreshSevenNightsCompletion() async {
    if (_refreshInFlight) return;
    _refreshInFlight = true;
    final token = AuthStorage.instance.accessToken?.trim();
    if (token == null || token.isEmpty) {
      checkingSevenNights = false;
      sevenNightsComplete = false;
      _refreshInFlight = false;
      update();
      return;
    }

    var journeyId = AppRoutes.guidedJourneyId;
    try {
      final journeys = await HomeJourneysService.instance.fetchJourneys();
      if (journeys.isNotEmpty && journeys.first.id.trim().isNotEmpty) {
        journeyId = journeys.first.id.trim();
      }
    } catch (_) {}

    try {
      final result = await JourneyProgressService.instance.startJourney(
        token: token,
        journeyId: journeyId,
      );
      sevenNightsComplete = result.isCompletedFlagFromApi;
    } catch (_) {
      sevenNightsComplete = false;
    } finally {
      checkingSevenNights = false;
      _refreshInFlight = false;
      if (!isClosed) update();
    }
  }

  /// Call after a session may have changed journey state so we re-read
  /// `startjourney` and `data.is_completed`.
  void syncSevenNightsFromServer() {
    unawaited(_refreshSevenNightsCompletion());
  }
}
