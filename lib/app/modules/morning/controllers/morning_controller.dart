import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';

import '../../../app.dart';
import '../../../shared/auth/auth_storage.dart';
import '../../../shared/notifications/push_notification_service.dart';
import '../../../shared/services/playback_access_gate.dart';
import '../../../shared/animation/tab_breath_phase.dart';
import '../../home/services/home_morning_audio_service.dart';
import '../../sleep/models/my_night_flow.dart';
import '../../sleep/services/my_night_flow_service.dart';
import '../models/morning_ritual_option.dart';
import '../models/my_morning_flow.dart';
import '../services/morning_rituals_service.dart';
import '../services/morning_session_service.dart';
import '../services/my_morning_flow_service.dart';
import '../../../shared/services/audio_playback_feedback.dart';
import '../../../shared/services/app_feedback.dart';
import '../../../shared/widgets/glass_action_dialog.dart';

class MorningController extends GetxController
    with GetSingleTickerProviderStateMixin {
  MorningController({this.autoStartFlow = false});

  final bool autoStartFlow;
  late final AnimationController sphereAnimationController;
  late final AudioPlayer _morningPlayer;
  StreamSubscription<PlayerState>? _morningPlayerSub;
  StreamSubscription<PlayerState>? _notificationAlarmSub;
  Timer? _morningStopTimer;
  bool _autoStartPending = false;
  bool _alarmAutoStartSequenceActive = false;
  MyMorningFlow? morningFlow;
  bool morningFlowLoading = false;
  String? morningFlowError;
  MyNightFlow? nightFlow;
  bool nightFlowLoading = false;
  String? nightFlowError;
  List<MorningRitualOption> ritualOptions = [];
  bool _isCarriedAlarmPlaying = false;
  bool isMorningFlowPreparing = false;
  bool get isCarriedAlarmPlaying => _isCarriedAlarmPlaying;
  bool get isMorningAudioPlaying => _morningPlayer.playing;
  bool get shouldShowStopSoundButton =>
      isMorningAudioPlaying || _isCarriedAlarmPlaying;

  @override
  void onInit() {
    super.onInit();
    sphereAnimationController = AnimationController(
      vsync: this,
      duration: TabBreathPhase.cycleDuration,
    )..repeat();
    _morningPlayer = AudioPlayer();
    _morningPlayerSub = _morningPlayer.playerStateStream.listen((state) {
      if (isMorningFlowPreparing && state.playing) {
        _endMorningFlowPreparing();
      }
      if (!isClosed) {
        update();
      }
    });
    _isCarriedAlarmPlaying =
        PushNotificationService.instance.isNotificationAlarmPlaybackActive;
    _notificationAlarmSub = PushNotificationService
        .instance
        .notificationAlarmPlayerStateStream
        .listen((_) {
          final isPlaying = PushNotificationService
              .instance
              .isNotificationAlarmPlaybackActive;
          if (_isCarriedAlarmPlaying != isPlaying) {
            _isCarriedAlarmPlaying = isPlaying;
            if (!isClosed) {
              update();
            }
          }
        });
    _autoStartPending = autoStartFlow;
    if (autoStartFlow) {
      _alarmAutoStartSequenceActive = true;
      isMorningFlowPreparing = true;
    }
    unawaited(_loadRituals());
    refreshMorningFlow();
    refreshNightFlow();
  }

  Future<void> _loadRituals() async {
    try {
      ritualOptions = await MorningRitualsService.instance.fetchRituals();
      if (!isClosed) {
        update();
      }
    } catch (_) {}
  }

  Future<void> refreshMorningFlow() async {
    final token = AuthStorage.instance.accessToken?.trim();
    if (token == null || token.isEmpty) {
      morningFlow = null;
      morningFlowError = null;
      morningFlowLoading = false;
      update();
      if (_autoStartPending) {
        _autoStartPending = false;
        unawaited(startMorningFlowPlayback(showErrors: false));
      }
      return;
    }

    morningFlowLoading = true;
    morningFlowError = null;
    update();

    try {
      morningFlow = await MyMorningFlowService.instance.fetchLatest(
        token: token,
      );
      morningFlowError = null;
    } catch (e) {
      morningFlow = null;
      morningFlowError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      morningFlowLoading = false;
      update();
      if (kDebugMode) {
        debugPrint(
          '[MorningController] refreshMorningFlow done flow=${morningFlow != null} '
          'autoStartPending=$_autoStartPending error=$morningFlowError',
        );
      }
      if (_autoStartPending) {
        _autoStartPending = false;
        if (kDebugMode) {
          debugPrint('[MorningController] autoStart pending -> start playback');
        }
        unawaited(startMorningFlowPlayback(showErrors: false));
      }
    }
  }

  Future<void> refreshNightFlow() async {
    final token = AuthStorage.instance.accessToken?.trim();
    if (token == null || token.isEmpty) {
      nightFlow = null;
      nightFlowError = null;
      nightFlowLoading = false;
      update();
      return;
    }

    nightFlowLoading = true;
    nightFlowError = null;
    update();

    try {
      nightFlow = await MyNightFlowService.instance.fetch(token: token);
      nightFlowError = null;
    } catch (e) {
      nightFlow = null;
      nightFlowError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      nightFlowLoading = false;
      update();
    }
  }

  String nightAlarmLine(BuildContext context) {
    if (nightFlowLoading) return 'Loading alarm...';
    final utc = nightFlow?.alarmTimeUtc;
    if (utc == null) {
      return 'No alarm set';
    }
    final local = utc.toLocal();
    final tod = TimeOfDay(hour: local.hour, minute: local.minute);
    final formatted = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(tod, alwaysUse24HourFormat: false);
    return 'Alarm set for ${formatted.toLowerCase()}';
  }

  String orbTitle() {
    if (morningFlowLoading) return 'Loading...';
    final t = morningFlow?.riseStyle?.name?.trim();
    if (t != null && t.isNotEmpty) return t;
    return 'Wake Me Gently';
  }

  String orbSubtitleLine1() {
    if (morningFlowLoading) return '...';
    final soundName = morningFlow?.soundName?.trim() ?? '';
    if (soundName.isNotEmpty) return soundName;
    return 'Ocean';
  }

  String orbSubtitle() {
  final line1 = orbSubtitleLine1().trim();
  final line2 = orbSubtitleLine2().trim();

  if (line2.isEmpty) return line1;
  return '$line1 + $line2';
}

  String orbSubtitleLine2() {
    if (morningFlowLoading) return '';
    return morningFlow?.practise?.trim() ?? '';
  }

  String detailLine() {
    if (morningFlowLoading) return 'Loading session...';
    final minutes = morningFlow?.riseStyle?.durationMinutes;
    final mode = morningFlow?.riseStyle?.mode?.trim() ?? '';
    if (minutes == null && mode.isEmpty) return 'Tap to edit';
    if (minutes == null) return _toTitleCase(mode);
    if (mode.isEmpty) return '$minutes min';
    return '$minutes min · ${_toTitleCase(mode)}';
  }

  String? get selectedSoundIdFromFlow => morningFlow?.soundId?.trim();

  String? get selectedRiseStyleIdFromFlow => morningFlow?.riseStyle?.id?.trim();

  String? get selectedPractiseFromFlow => morningFlow?.practise?.trim();

  void _endMorningFlowPreparing() {
    if (!isMorningFlowPreparing && !_alarmAutoStartSequenceActive) return;
    isMorningFlowPreparing = false;
    _alarmAutoStartSequenceActive = false;
    if (!isClosed) update();
  }

  Future<void> startMorningFlowPlayback({bool showErrors = true}) async {
    final flow = morningFlow;
    if (kDebugMode) {
      debugPrint(
        '[MorningController] startMorningFlowPlayback flow=${flow != null} '
        'loading=$morningFlowLoading showErrors=$showErrors',
      );
    }

    final preparingFromAlarm =
        _alarmAutoStartSequenceActive || _autoStartPending;
    if (preparingFromAlarm || isMorningFlowPreparing) {
      isMorningFlowPreparing = true;
      if (!isClosed) update();
    }

    try {
      if (flow == null) {
        if (morningFlowLoading) {
          _autoStartPending = true;
          if (kDebugMode) {
            debugPrint('[MorningController] flow loading, queueing autoStart');
          }
          return;
        }
        _showNoMorningAudioPopup();
        _endMorningFlowPreparing();
        return;
      }

      if (PlaybackAccessGate.isSoundLocked(flow.soundName)) {
        PlaybackAccessGate.openPaywall();
        _endMorningFlowPreparing();
        return;
      }

      final durationMinutes = await _resolveMorningDurationMinutes(flow);
      if (kDebugMode) {
        debugPrint(
          '[MorningController] durationMinutes=$durationMinutes '
          'riseStyleId=${flow.riseStyle?.id}',
        );
      }
      if (durationMinutes <= 0) {
        if (showErrors) {
          AppFeedback.showMessage(
            title: 'Morning',
            message: 'Could not determine morning duration.',
          );
        }
        _endMorningFlowPreparing();
        return;
      }

      final soundUrl = await _resolveMorningSoundUrl(flow);
      if (kDebugMode) {
        debugPrint('[MorningController] resolved morning sound url=$soundUrl');
      }
      if (soundUrl == null || soundUrl.isEmpty) {
        _showNoMorningAudioPopup();
        _endMorningFlowPreparing();
        return;
      }

      if (_isCarriedAlarmPlaying) {
        await PushNotificationService.instance.stopNotificationAlarmPlayback();
        _isCarriedAlarmPlaying = false;
      }

      _morningStopTimer?.cancel();
      _morningStopTimer = null;

      try {
        await _morningPlayer.stop();
        await _morningPlayer.setAudioSource(AudioSource.uri(Uri.parse(soundUrl)));
        await _morningPlayer.setLoopMode(LoopMode.one);
        await _morningPlayer.play();
        if (kDebugMode) {
          debugPrint('[MorningController] morning audio playback started');
        }
      } catch (e, st) {
        if (kDebugMode) {
          debugPrint('[MorningController] morning audio playback failed: $e');
          debugPrint('$st');
        }
        if (showErrors) {
          AudioPlaybackFeedback.showLoadingSoundSnackbar();
        }
        _endMorningFlowPreparing();
        return;
      }

      _morningStopTimer = Timer(Duration(minutes: durationMinutes), () {
        unawaited(stopMorningForNavigation());
      });
      if (!isClosed) {
        update();
      }
    } catch (_) {
      _endMorningFlowPreparing();
      rethrow;
    }
  }

  void _showNoMorningAudioPopup() {
    AppFeedback.showMessage(
      title: 'Morning',
      message:
          'No morning audio found. Set your morning ritual to choose a sound.',
      primaryText: 'Set up',
      onPrimaryTap: () {
        Get.back<void>();
        Get.toNamed(
          AppRoutes.morningFullView,
          arguments: {
            'soundId': selectedSoundIdFromFlow,
            'riseStyleId': selectedRiseStyleIdFromFlow,
            'practise': selectedPractiseFromFlow,
          },
        );
      },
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

  Future<void> stopMorningForNavigation() async {
    _morningStopTimer?.cancel();
    _morningStopTimer = null;
    _alarmAutoStartSequenceActive = false;
    isMorningFlowPreparing = false;
    try {
      await _morningPlayer.stop();
    } catch (_) {}
    if (!isClosed) {
      update();
    }
  }

  /// Stops morning flow audio when pushing routes off the main tab shell.
  static void stopPlaybackOnRouteChange(Routing? routing) {
    if (!Get.isRegistered<MorningController>()) return;
    final route = routing?.current;
    if (route == null ||
        route == AppRoutes.home ||
        route == AppRoutes.calm ||
        route == AppRoutes.root) {
      return;
    }
    unawaited(Get.find<MorningController>().stopMorningForNavigation());
  }

  Future<void> stopCarriedAlarmSound() async {
    await PushNotificationService.instance.stopNotificationAlarmPlayback();
    _isCarriedAlarmPlaying = false;
    if (!isClosed) {
      update();
    }
  }

  Future<void> stopAllMorningSounds() async {
    await stopMorningForNavigation();
    await stopCarriedAlarmSound();
  }

  Future<int> _resolveMorningDurationMinutes(MyMorningFlow flow) async {
    final embedded = flow.riseStyle?.durationMinutes ?? 0;
    if (embedded > 0) return embedded;

    final riseStyleId = flow.riseStyle?.id?.trim();
    if (riseStyleId == null || riseStyleId.isEmpty) return 0;

    try {
      final token = AuthStorage.instance.accessToken?.trim() ?? '';
      final sessions = await MorningSessionService.instance.fetchSessions(
        token: token,
      );
      if (kDebugMode) {
        debugPrint(
          '[MorningController] fetched ${sessions.length} rise styles for id=$riseStyleId',
        );
      }
      for (final session in sessions) {
        if (session.id == riseStyleId) {
          return session.durationMinutes;
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[MorningController] rise style lookup failed: $e');
      }
    }
    return 0;
  }

  Future<String?> _resolveMorningSoundUrl(MyMorningFlow flow) async {
    // Prefer the rise sound (`rise_soundurl`) since the morning flow opens
    // with a wake-up cue; fall back to the body sound for older payloads.
    final riseDirect = flow.riseSoundUrl?.trim();
    if (riseDirect != null && riseDirect.isNotEmpty) return riseDirect;

    final bodyDirect = flow.soundUrl?.trim();
    if (bodyDirect != null && bodyDirect.isNotEmpty) return bodyDirect;

    final items = await HomeMorningAudioService.instance.fetchMorningAudio();
    if (kDebugMode) {
      debugPrint(
        '[MorningController] morningaudio catalog count=${items.length}',
      );
    }
    if (items.isEmpty) return null;

    final ids = <String?>[flow.riseSoundId?.trim(), flow.soundId?.trim()];
    for (final id in ids) {
      if (id == null || id.isEmpty) continue;
      for (final item in items) {
        if (item.id == id && item.audioUrl.isNotEmpty) {
          return item.audioUrl;
        }
      }
    }

    final names = <String?>[
      flow.riseSoundName?.trim().toLowerCase(),
      flow.soundName?.trim().toLowerCase(),
    ];
    for (final name in names) {
      if (name == null || name.isEmpty) continue;
      for (final item in items) {
        if (item.name.trim().toLowerCase() == name &&
            item.audioUrl.isNotEmpty) {
          return item.audioUrl;
        }
      }
    }
    return null;
  }

  String _toTitleCase(String input) {
    return input
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .map((part) => part[0].toUpperCase() + part.substring(1).toLowerCase())
        .join(' ');
  }

  @override
  void onClose() {
    _morningStopTimer?.cancel();
    _morningPlayerSub?.cancel();
    _notificationAlarmSub?.cancel();
    unawaited(stopMorningForNavigation());
    unawaited(_morningPlayer.dispose());
    sphereAnimationController.dispose();
    super.onClose();
  }
}
