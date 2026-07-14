import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app.dart';
import '../../../shared/animation/tab_breath_phase.dart';
import '../../../shared/auth/auth_storage.dart';
import '../../../shared/notifications/push_notification_service.dart';
import '../../../shared/services/playback_access_gate.dart';
import '../models/my_night_flow.dart';
import '../services/my_night_flow_service.dart';
import '../services/night_audio_service.dart';
import '../services/sleep_alarm_preferences.dart';
import '../services/sleep_session_playback.dart';
import '../../../shared/services/audio_playback_feedback.dart';
import '../../../shared/services/app_feedback.dart';
import '../../../shared/widgets/glass_action_dialog.dart';

class SleepViewController extends GetxController
    with GetSingleTickerProviderStateMixin, WidgetsBindingObserver {
  /// After "fade after sleep", stop playback (typo "half year" → half hour).
  static const Duration fadeAfterSleepPlayDuration = Duration(minutes: 30);

  late final AnimationController sphereAnimationController;

  late final SleepSessionPlayback _sleepPlayback;

  Timer? _sleepStopTimer;
  Timer? _alarmRingTimer;
  DateTime? _scheduledAlarmLocal;
  DateTime? _lastAlarmTriggeredAt;
  DateTime? _sleepSessionEndTime;

  MyNightFlow? nightFlow;
  bool nightFlowLoading = false;
  String? nightFlowError;

  /// True after audio URL is loaded for this session; cleared on [stop], kept on [pause].
  bool _sleepAudioPrepared = false;
  bool _sleepStartInFlight = false;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    sphereAnimationController = AnimationController(
      vsync: this,
      duration: TabBreathPhase.cycleDuration,
    )..repeat();

    _sleepPlayback = SleepSessionPlayback(onStateChanged: update);
    _sleepPlayback.bindStateListener();
    PushNotificationService.instance.stopSleepForAlarm = stopSleepForNavigation;

    nightFlowLoading = AuthStorage.instance.isLoggedIn;
    refreshNightFlow();
  }

  @override
  void onClose() {
    if (identical(
      PushNotificationService.instance.stopSleepForAlarm,
      stopSleepForNavigation,
    )) {
      PushNotificationService.instance.stopSleepForAlarm = null;
    }
    WidgetsBinding.instance.removeObserver(this);
    _sleepStopTimer?.cancel();
    _alarmRingTimer?.cancel();
    unawaited(_stopSleepMelody());
    unawaited(_sleepPlayback.dispose());
    sphereAnimationController.dispose();
    super.onClose();
  }

  /// Stops night sleep playback when an alarm or snooze alarm fires.
  static Future<void> stopForAlarm() async {
    if (!Get.isRegistered<SleepViewController>()) return;
    try {
      await Get.find<SleepViewController>().stopSleepForNavigation();
    } catch (_) {}
  }

  /// Stops sleep-session audio when a full-screen route is opened on top of tabs.
  static void stopPlaybackOnRouteChange(Routing? routing) {
    if (!Get.isRegistered<SleepViewController>()) return;
    final route = routing?.current;
    if (route == null ||
        route == AppRoutes.home ||
        route == AppRoutes.calm ||
        route == AppRoutes.root) {
      return;
    }
    unawaited(Get.find<SleepViewController>().stopSleepForNavigation());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _reconcileAlarmOnResume();
      return;
    }
    if (state == AppLifecycleState.detached) {
      _sleepStopTimer?.cancel();
      _alarmRingTimer?.cancel();
      unawaited(_stopSleepMelody());
    }
  }

  bool get isSleepMelodyPlaying => _sleepPlayback.isPlaying;

  bool get _hasConfiguredNightSound {
    final f = nightFlow;
    if (f == null) return false;
    final nameOk = f.soundName != null && f.soundName!.trim().isNotEmpty;
    final idOk = f.soundId != null && f.soundId!.trim().isNotEmpty;
    return nameOk || idOk;
  }

  /// Under orb label: only switches when night flow has a sound.
  String sleepSphereActionLabel() {
    if (!_hasConfiguredNightSound) return 'Start sleep';
    return isSleepMelodyPlaying ? 'Sleep Started' : 'Start sleep';
  }

  Future<void> refreshNightFlow() async {
    if (!AuthStorage.instance.isLoggedIn) {
      nightFlow = null;
      nightFlowError = null;
      nightFlowLoading = false;
      clearAlarmScheduling();
      update();
      return;
    }

    final token = AuthStorage.instance.accessToken!.trim();

    nightFlowLoading = true;
    nightFlowError = null;
    update();

    try {
      nightFlow = await MyNightFlowService.instance.fetch(token: token);
      nightFlowError = null;
      if (nightFlow?.alarmTimeUtc != null) {
        await SleepAlarmPreferences.seedFromUtcIfMissing(
          nightFlow!.alarmTimeUtc!,
        );
      }
    } catch (e) {
      nightFlow = null;
      nightFlowError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      nightFlowLoading = false;
      _scheduleAlarmRing();
      _prewarmSleepTracksInBackground();
      update();
    }
  }

  void _prewarmSleepTracksInBackground() {
    final flow = nightFlow;
    if (flow == null) return;
    unawaited(
      NightAudioService.instance.prewarmSleepSessionCache(
        startSoundId: flow.soundId,
      ),
    );
  }

  Future<void> _configureSleepAudioSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(
        const AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.playback,
          avAudioSessionCategoryOptions:
              AVAudioSessionCategoryOptions.mixWithOthers,
          androidAudioAttributes: AndroidAudioAttributes(
            contentType: AndroidAudioContentType.music,
            usage: AndroidAudioUsage.media,
          ),
          androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
        ),
      );
      await session.setActive(true);
    } catch (_) {}
  }

  /// Cancels in-app and OS alarm scheduling (e.g. on logout).
  void clearAlarmScheduling() {
    _alarmRingTimer?.cancel();
    _alarmRingTimer = null;
    _scheduledAlarmLocal = null;
    unawaited(PushNotificationService.instance.cancelExactNightAlarm());
  }

  /// Drops cached night-flow alarm state after sign-out.
  void resetAfterLogout() {
    clearAlarmScheduling();
    _lastAlarmTriggeredAt = null;
    nightFlow = null;
    nightFlowError = null;
    nightFlowLoading = false;
    if (!isClosed) update();
  }

  void _scheduleAlarmRing() {
    clearAlarmScheduling();
    if (!AuthStorage.instance.isLoggedIn) return;

    final targetLocal = _nextAlarmLocal();
    if (targetLocal == null) return;

    _scheduledAlarmLocal = targetLocal;
    unawaited(
      PushNotificationService.instance.scheduleExactNightAlarm(
        alarmTimeLocal: targetLocal,
        title: 'Wake Me Gently',
        body: 'Time to begin your morning flow',
      ),
    );
    final delay = targetLocal.difference(DateTime.now());
    if (delay <= Duration.zero) return;

    _alarmRingTimer = Timer(delay, () {
      _scheduledAlarmLocal = null;
      unawaited(_triggerAlarmRing());
      _scheduleAlarmRing();
    });
  }

  void _reconcileAlarmOnResume() {
    if (!AuthStorage.instance.isLoggedIn) {
      clearAlarmScheduling();
      return;
    }

    final scheduled = _scheduledAlarmLocal;
    if (scheduled == null) {
      _scheduleAlarmRing();
      return;
    }

    final now = DateTime.now();
    if (!now.isBefore(scheduled)) {
      final alreadyTriggeredAt = _lastAlarmTriggeredAt;
      final alreadyTriggeredForSameMinute =
          alreadyTriggeredAt != null &&
          alreadyTriggeredAt.year == scheduled.year &&
          alreadyTriggeredAt.month == scheduled.month &&
          alreadyTriggeredAt.day == scheduled.day &&
          alreadyTriggeredAt.hour == scheduled.hour &&
          alreadyTriggeredAt.minute == scheduled.minute;

      if (!alreadyTriggeredForSameMinute) {
        unawaited(_triggerAlarmRing());
      }
      _scheduleAlarmRing();
    }
  }

  Future<void> _triggerAlarmRing() async {
    if (!AuthStorage.instance.isLoggedIn) return;
    if (Get.currentRoute == AppRoutes.alarmScreen) return;
    await SleepViewController.stopForAlarm();
    _lastAlarmTriggeredAt = DateTime.now();
    final wakeLabel = nightFlow?.soundName?.trim();
    String? alarmAudioUrl;
    try {
      final flow = nightFlow;
      if (flow != null) {
        alarmAudioUrl = await _resolveNightAudioUrl(flow);
      }
    } catch (_) {}
    await PushNotificationService.instance.openAlarmScreen(<String, dynamic>{
      'backgroundAsset': 'assets/images/morningBck.png',
      'popupTitle': 'Wake Me Gently',
      'popupSubtitle': wakeLabel != null && wakeLabel.isNotEmpty
          ? '$wakeLabel + Breathwork'
          : 'Ocean + Breathwork',
      'alarmAudioUrl': alarmAudioUrl,
    });
  }

  String displaySoundName() {
    if (nightFlowLoading) return '…';
    final n = nightFlow?.soundName?.trim();
    if (n != null && n.isNotEmpty) return n;
    return 'No Sound Selected';
  }

  String? get displaySoundIconUrl {
    final url = nightFlow?.alarmIcon?.trim();
    if (url == null || url.isEmpty) return null;
    return url;
  }

  String displaySoundBehaviour() {
    if (nightFlowLoading) return '…';
    final raw = nightFlow?.soundBehaviour?.trim();
    if (raw == null || raw.isEmpty) {
      return 'No Behaviour Selected';
    }
    final lower = raw.toLowerCase();
    if (lower == 'stay all night') return 'Stay All Night';
    if (lower == 'fade after sleep' || lower.contains('fade')) {
      return 'Fade after sleep';
    }
    return raw
        .split(RegExp(r'\s+'))
        .map((part) {
          if (part.isEmpty) return part;
          return part[0].toUpperCase() + part.substring(1).toLowerCase();
        })
        .join(' ');
  }

  String alarmLine(BuildContext context) {
    if (nightFlowLoading) return 'Loading alarm…';
    final time = _resolvedAlarmLocalTime();
    if (time == null) {
      return 'No alarm set';
    }
    final formatted = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(time, alwaysUse24HourFormat: false);
    return 'Alarm set for ${formatted.toLowerCase()}';
  }

  TimeOfDay? _resolvedAlarmLocalTime() {
    if (!AuthStorage.instance.isLoggedIn) return null;

    final stored = SleepAlarmPreferences.readLocalTime();
    if (stored != null) return stored;

    final utc = nightFlow?.alarmTimeUtc;
    if (utc == null) return null;
    final local = utc.toLocal();
    return TimeOfDay(hour: local.hour, minute: local.minute);
  }

  bool _isFadeAfterSleepBehaviour() {
    final raw = nightFlow?.soundBehaviour?.trim().toLowerCase() ?? '';
    return raw.contains('fade');
  }

  DateTime? _nextAlarmLocal() {
    final time = _resolvedAlarmLocalTime();
    if (time == null) return null;
    final now = DateTime.now();
    var target = DateTime(
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    while (!target.isAfter(now)) {
      target = target.add(const Duration(days: 1));
    }
    return target;
  }

  void _clearSleepSessionEndSchedule() {
    _sleepStopTimer?.cancel();
    _sleepStopTimer = null;
    _sleepSessionEndTime = null;
  }

  void _pauseSleepSessionEndTimer() {
    _sleepStopTimer?.cancel();
    _sleepStopTimer = null;
  }

  /// Sets when the current sleep session should end based on sound behaviour.
  void _armSleepSessionEnd({required bool freshSession}) {
    if (freshSession || _sleepSessionEndTime == null) {
      if (_isFadeAfterSleepBehaviour()) {
        _sleepSessionEndTime =
            DateTime.now().add(fadeAfterSleepPlayDuration);
      } else {
        _sleepSessionEndTime = _nextAlarmLocal();
      }
    }
    _scheduleSleepSessionEndTimer();
  }

  void _scheduleSleepSessionEndTimer() {
    _sleepStopTimer?.cancel();
    _sleepStopTimer = null;

    final endTime = _sleepSessionEndTime;
    if (endTime == null) {
      // Stay all night with no alarm: keep playing until the user stops.
      return;
    }

    final remaining = endTime.difference(DateTime.now());
    if (remaining <= Duration.zero) {
      unawaited(_stopSleepMelody());
      return;
    }

    _sleepStopTimer = Timer(remaining, () {
      unawaited(_stopSleepMelody());
    });
  }

  Future<String?> _resolveNightAudioUrl(MyNightFlow flow) async {
    final items = await NightAudioService.instance.fetchNightAudio();
    if (items.isEmpty) return null;

    final sid = flow.soundId?.trim();
    if (sid != null && sid.isNotEmpty) {
      for (final e in items) {
        if (e.id == sid && e.audioUrl.isNotEmpty) return e.audioUrl;
      }
    }

    final wantName = flow.soundName?.trim().toLowerCase();
    if (wantName != null && wantName.isNotEmpty) {
      for (final e in items) {
        if (e.name.trim().toLowerCase() == wantName && e.audioUrl.isNotEmpty) {
          return e.audioUrl;
        }
      }
      for (final e in items) {
        final n = e.name.toLowerCase();
        if ((n.contains(wantName) || wantName.contains(n)) &&
            e.audioUrl.isNotEmpty) {
          return e.audioUrl;
        }
      }
    }
    return null;
  }

  Future<void> _stopSleepMelody() async {
    _clearSleepSessionEndSchedule();
    _sleepAudioPrepared = false;
    try {
      await _sleepPlayback.stop();
    } catch (_) {}
    update();
  }

  /// Stop playback when leaving Sleep screen to another route.
  Future<void> stopSleepForNavigation() async {
    await _stopSleepMelody();
  }

  Future<void> toggleSleepMelodyOnSphereTap() async {
    if (_sleepStartInFlight || nightFlowLoading) return;

    if (_sleepPlayback.isPlaying) {
      _pauseSleepSessionEndTimer();
      try {
        await _sleepPlayback.pause();
      } catch (_) {}
      update();
      return;
    }

    if (_sleepAudioPrepared) {
      try {
        await _sleepPlayback.resume();
        _scheduleSleepSessionEndTimer();
        update();
        return;
      } catch (_) {
        await _stopSleepMelody();
      }
    }

    final token = AuthStorage.instance.accessToken?.trim();
    if (token == null || token.isEmpty) {
      AppFeedback.showMessage(
        title: 'Sleep',
        message: 'Sign in and set up your night sound first.',
      );
      return;
    }

    final flow = nightFlow;
    if (flow == null ||
        (flow.soundName == null || flow.soundName!.trim().isEmpty) &&
            (flow.soundId == null || flow.soundId!.trim().isEmpty)) {
      AppFeedback.showMessage(
        title: 'Sleep',
        message: 'Choose a sound under Tap to edit, then try again.',
      );
      return;
    }

    if (PlaybackAccessGate.isSoundLocked(flow.soundName)) {
      PlaybackAccessGate.openPaywall();
      return;
    }

    _sleepStartInFlight = true;
    update();

    try {
      final items = await NightAudioService.instance.orderedSleepSessionItems(
        startSoundId: flow.soundId,
      );
      if (items.isEmpty) {
        AppFeedback.showMessage(
          title: 'Sleep',
          message: 'Could not load night sounds. Try again in a moment.',
        );
        return;
      }

      final sources = await NightAudioService.instance.buildSleepSessionSources(
        items: items,
      );
      if (sources.isEmpty) {
        AppFeedback.showMessage(
          title: 'Sleep',
          message: 'Could not load night sounds. Try again in a moment.',
        );
        return;
      }

      await _configureSleepAudioSession();
      await _sleepPlayback.start(sources);
      _sleepAudioPrepared = true;
      if (kDebugMode) {
        debugPrint(
          '[SleepViewController] sleep session started with ${sources.length} '
          'tracks (first=${items.first.name}, selectedId=${flow.soundId})',
        );
      }

      _armSleepSessionEnd(freshSession: true);
      update();
    } catch (e, st) {
      _sleepAudioPrepared = false;
      if (kDebugMode) {
        debugPrint('[SleepViewController] sleep start failed: $e\n$st');
      }
      AudioPlaybackFeedback.showLoadingSoundSnackbar();
    } finally {
      _sleepStartInFlight = false;
      if (!isClosed) update();
    }
  }

  void showLoginRequiredForNightFlowEdit() {
    GlassActionDialog.show(
      title: 'Login Required',
      message: 'Please sign in to set your night sound and alarm.',
      primaryText: 'Login',
      secondaryText: 'Not now',
      onPrimaryTap: () {
        Get.back<void>();
        Get.toNamed(AppRoutes.onboardingLogin);
      },
      onSecondaryTap: () => Get.back<void>(),
    );
  }

  void _showSubscriptionRequiredPopup() {
    GlassActionDialog.show(
  title: 'Subscription Required',
  message:
      'Your free trial is over. Subscribe to continue unlimited sounds and alarms.',
  primaryText: 'View Plans',
  secondaryText: 'Not now',
  onPrimaryTap: () {
    Get.back<void>();
    Get.toNamed(AppRoutes.subscriptionPlans);
  },
  onSecondaryTap: () {
    Get.back<void>();
  },
);
  }
}
