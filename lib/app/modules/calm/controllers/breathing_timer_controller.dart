import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';

import '../../../app.dart';
import '../../../shared/animation/tab_breath_phase.dart';
import '../../../shared/auth/auth_storage.dart';
import '../../../shared/services/audio_playback_feedback.dart';
import '../../../shared/services/playback_access_service.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../../sleep/controllers/sleep_tab_gate_controller.dart';
import '../services/journey_completion_storage.dart';
import '../services/journey_day_service.dart';
import '../services/journey_progress_service.dart';
import '../views/calm_flow_step_view.dart';
import '../../../shared/widgets/glass_action_dialog.dart';

class BreathingTimerController extends GetxController
    with GetSingleTickerProviderStateMixin, WidgetsBindingObserver {
  BreathingTimerController({
    this.journeyId,
    this.isHomeGuidedJourney = false,
    required this.activeTab,
  });

  final String? journeyId;
  final bool isHomeGuidedJourney;
  final AppBottomTab activeTab;

  String sessionTitle = 'Guided Journey';
  List<String> flowIds = [];

  JourneyDayStep? _activeStep;
  String? _currentJourneyDayId;
  int _currentDayNumber = 0;
  bool _completionReported = false;
  bool _isJourneyFullyCompleted = false;
  bool _goHomeOnCompletionTap = false;
  bool _isExiting = false;
  int _journeyCurrentDay = 0;
  int _journeyTotalDays = 0;
  int _journeyLastCompletedDay = 0;
  int _journeyCurrentStreak = 0;

  int get journeyCurrentDay =>
      _journeyCurrentDay > 0 ? _journeyCurrentDay : _currentDayNumber;
  int get journeyTotalDays => _journeyTotalDays > 0 ? _journeyTotalDays : 7;
  int get journeyLastCompletedDay => _journeyLastCompletedDay;
  int get journeyCurrentStreak => _journeyCurrentStreak;

  static const _sessionCompletionDurationSeconds = 30;
  bool _completionDialogShown = false;

  late final AudioPlayer _audioPlayer;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration?>? _durationSub;
  StreamSubscription<PlayerState>? _playerStateSub;
  Timer? _sessionTimer;

  bool isPlaying = false;
  int _sessionSecondsRemaining = 0;
  Duration _audioPosition = Duration.zero;
  Duration? _audioDuration;

  /// 0–1 progress for the current journey day ring while audio plays.
  double get currentDaySessionProgress {
    final durationMs = _effectiveAudioDurationMs;
    if (durationMs <= 0) return 0.0;

    final stepUrl = _activeStep?.audio?.url.trim() ?? '';
    if (stepUrl.isEmpty && _sessionSecondsRemaining > 0) {
      final elapsed =
          _sessionCompletionDurationSeconds - _sessionSecondsRemaining;
      return (elapsed / _sessionCompletionDurationSeconds).clamp(0.0, 1.0);
    }

    return (_audioPosition.inMilliseconds / durationMs).clamp(0.0, 1.0);
  }

  int get _effectiveAudioDurationMs {
    final fromPlayer = _audioDuration?.inMilliseconds ?? 0;
    if (fromPlayer > 0) return fromPlayer;

    final audioSeconds = _activeStep?.audio?.durationSeconds ?? 0;
    if (audioSeconds > 0) return audioSeconds * 1000;

    final stepSeconds = _activeStep?.durationSeconds ?? 0;
    if (stepSeconds > 0) return stepSeconds * 1000;

    if (_sessionSecondsRemaining > 0) {
      return _sessionCompletionDurationSeconds * 1000;
    }
    return 0;
  }

  late final AnimationController pulseController;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    print(
      '[BreathingTimer] onInit journeyId=${journeyId ?? "(null)"} '
      '(countdown only runs after session audio starts or journey day loads)',
    );
    _audioPlayer = AudioPlayer();
    _positionSub = _audioPlayer.positionStream.listen((position) {
      if (!isHomeGuidedJourney) return;
      _audioPosition = position;
      if (!isClosed && !_isExiting) update();
    });
    _durationSub = _audioPlayer.durationStream.listen((duration) {
      if (!isHomeGuidedJourney) return;
      if (duration != null && duration.inMilliseconds > 0) {
        _audioDuration = duration;
        if (!isClosed && !_isExiting) update();
      }
    });
    _playerStateSub = _audioPlayer.playerStateStream.listen((state) {
      if (isPlaying != state.playing) {
        isPlaying = state.playing;
      }
      if (isHomeGuidedJourney &&
          !_isExiting &&
          !_completionDialogShown &&
          !isClosed &&
          state.processingState == ProcessingState.completed) {
        unawaited(_finishSessionAndShowCompletionPopup());
      } else if (!isClosed && !_isExiting) {
        update();
      }
    });
    pulseController = AnimationController(
      vsync: this,
      duration: TabBreathPhase.cycleDuration,
    );
    pulseController.repeat();
    if (!isHomeGuidedJourney) return;
    final id = journeyId?.trim();
    if (id != null && id.isNotEmpty) {
      _goHomeOnCompletionTap = true;
      unawaited(_bootstrapJourneyFromHome(id));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      _sessionTimer?.cancel();
      unawaited(_disposeAudio());
    }
  }

  Future<void> _bootstrapJourneyFromHome(String id) async {
    if (_isExiting || isClosed) return;

    // Step A — start / resume journey on the server.
    StartJourneyResult? startResult;
    try {
      startResult = await _startJourney(id);
      print(
        '[BreathingTimer] startjourney completed. '
        'currentDay=${startResult.currentDay} '
        'lastCompletedDay=${startResult.lastCompletedDay} '
        'isCompleted=${startResult.isCompletedFlagFromApi} '
        'lastCompletedAt=${startResult.lastCompletedAt?.toIso8601String() ?? "(null)"}',
      );
    } catch (e, st) {
      print('[BreathingTimer] startjourney error: $e\n$st');
    }
    if (_isExiting || isClosed) return;

    if (startResult != null && startResult.isCompletedFlagFromApi) {
      _isJourneyFullyCompleted = true;
      _goHomeOnCompletionTap = true;
      _syncSleepTabGateCompletion();
      _showCompletionPopupIfNeeded();
      return;
    }

    if (startResult != null) {
      final lastCompletedAt = startResult.lastCompletedAt;
      if (JourneyProgressDates.isSessionCompletedToday(lastCompletedAt)) {
        if (lastCompletedAt != null) {
          await JourneyCompletionStorage.saveLastCompletedAt(id, lastCompletedAt);
        }
        _applyStreakStripFromStartResult(startResult);
        _showTodayProgressCompletedPopup();
        return;
      }
    }

    // Step B — load journey day content (getjourneyday).
    List<JourneyDayItem> cachedDays = const [];
    DateTime? lastCompletedAtFromDays;
    try {
      final dayFetch =
          await JourneyDayService.instance.fetchJourneyDaysWithMeta(id);
      cachedDays = dayFetch.days;
      lastCompletedAtFromDays = dayFetch.lastCompletedAt;
      _applyJourneyProgressFromDayFetch(dayFetch);
      print(
        '[BreathingTimer] getjourneyday: ${cachedDays.length} day(s) '
        'currentDay=$_journeyCurrentDay '
        'lastCompletedDay=$_journeyLastCompletedDay '
        'totalDays=$_journeyTotalDays '
        'lastCompletedAt=${lastCompletedAtFromDays?.toIso8601String() ?? "(null)"}',
      );
    } catch (e, st) {
      print('[BreathingTimer] getjourneyday error: $e\n$st');
    }
    if (_isExiting || isClosed) return;

    final lastCompletedAt = lastCompletedAtFromDays ?? startResult?.lastCompletedAt;
    if (JourneyProgressDates.isSessionCompletedToday(lastCompletedAt)) {
      if (lastCompletedAt != null) {
        await JourneyCompletionStorage.saveLastCompletedAt(id, lastCompletedAt);
      }
      if (startResult != null) {
        _applyStreakStripFromStartResult(startResult);
      }
      _showTodayProgressCompletedPopup();
      return;
    }

    // Step C — load user progress for day indicator.
    await _loadMyJourneyProgress(id);
    if (_isExiting || isClosed) return;

    if (startResult != null) {
      if (startResult.currentStreak != null && startResult.currentStreak! > 0) {
        _journeyCurrentStreak = startResult.currentStreak!.clamp(0, 7);
      }
      if (startResult.currentDay != null && startResult.currentDay! > 0) {
        _journeyCurrentDay = startResult.currentDay!;
      }
      if (startResult.lastCompletedDay != null) {
        _journeyLastCompletedDay = startResult.lastCompletedDay!.clamp(0, 7);
      } else if (startResult.currentDay != null && startResult.currentDay! > 1) {
        _journeyLastCompletedDay = startResult.currentDay! - 1;
      }
    }
    if (!isClosed) update();

    await _applyJourneyDay(cachedDays);
  }

  void _syncSleepTabGateCompletion() {
    if (!Get.isRegistered<SleepTabGateController>()) return;
    Get.find<SleepTabGateController>().syncSevenNightsFromServer();
  }

  Future<StartJourneyResult> _startJourney(String journeyId) async {
    final token = AuthStorage.instance.accessToken?.trim();
    if (token == null || token.isEmpty) {
      return const StartJourneyResult(
        isCompletedFlagFromApi: false,
        currentStreak: null,
      );
    }
    try {
      return await JourneyProgressService.instance.startJourney(
        token: token,
        journeyId: journeyId,
      );
    } catch (_) {
      return const StartJourneyResult(
        isCompletedFlagFromApi: false,
        currentStreak: null,
      );
    }
  }

  void _applyStreakStripFromStartResult(StartJourneyResult result) {
    final streak = result.currentStreak ?? 0;
    if (streak > 0) {
      _journeyCurrentStreak = streak.clamp(0, 7);
    }
    if (result.currentDay != null && result.currentDay! > 0) {
      _journeyCurrentDay = result.currentDay!;
    }
    if (result.lastCompletedDay != null) {
      _journeyLastCompletedDay = result.lastCompletedDay!.clamp(0, 7);
    } else if (result.currentDay != null && result.currentDay! > 1) {
      _journeyLastCompletedDay = result.currentDay! - 1;
    }
    final total = result.totalDays;
    if (total != null && total > 0) {
      _journeyTotalDays = total;
    } else if (_journeyTotalDays <= 0) {
      _journeyTotalDays = 7;
    }
    if (!isClosed) update();
  }

  void _applyJourneyProgressFromDayFetch(JourneyDaysFetchResult fetch) {
    if (fetch.currentDay != null && fetch.currentDay! > 0) {
      _journeyCurrentDay = fetch.currentDay!;
    }
    if (fetch.totalDays != null && fetch.totalDays! > 0) {
      _journeyTotalDays = fetch.totalDays!;
    }
    if (fetch.lastCompletedDay != null) {
      _journeyLastCompletedDay = fetch.lastCompletedDay!.clamp(0, 7);
    } else if (fetch.currentDay != null && fetch.currentDay! > 1) {
      _journeyLastCompletedDay = fetch.currentDay! - 1;
    }
    if (fetch.currentStreak != null && fetch.currentStreak! > 0) {
      _journeyCurrentStreak = fetch.currentStreak!.clamp(0, 7);
    }
    if (!isClosed) update();
  }

  Future<void> _loadMyJourneyProgress(String journeyId) async {
    final token = AuthStorage.instance.accessToken?.trim();
    if (token == null || token.isEmpty) return;
    try {
      final item = await JourneyProgressService.instance.fetchMyJourney(
        token: token,
        journeyId: journeyId,
      );
      if (item == null || isClosed) return;
      _journeyCurrentDay = item.currentDay;
      _journeyTotalDays = item.totalDays;
    } catch (_) {}
  }

  Future<void> _completeJourneyDayIfNeeded() async {
    if (!isHomeGuidedJourney) return;
    if (_completionReported || _isExiting || isClosed) return;
    final id = journeyId?.trim();
    final token = AuthStorage.instance.accessToken?.trim();
    if (id == null || id.isEmpty || token == null || token.isEmpty) {
      print(
        '[BreathingTimer] completeDay skipped '
        '(journeyId=${id == null || id.isEmpty ? "missing" : "ok"}, '
        'token=${token == null || token.isEmpty ? "missing" : "ok"})',
      );
      return;
    }
    _completionReported = true;
    try {
      final result = await JourneyProgressService.instance.completeDay(
        token: token,
        journeyId: id,
      );
      _isJourneyFullyCompleted = result.isJourneyFullyCompleted;
      if (result.currentDay != null && result.currentDay! > 0) {
        _journeyCurrentDay = result.currentDay!;
      }
      if (result.lastCompletedDay != null) {
        _journeyLastCompletedDay = result.lastCompletedDay!.clamp(0, 7);
      }
      final completionTime = result.lastCompletedAt ?? result.updatedAt;
      if (completionTime != null) {
        await JourneyCompletionStorage.saveLastCompletedAt(id, completionTime);
      }
      _syncSleepTabGateCompletion();
      final journeyIdForRefresh = id;
      if (journeyIdForRefresh.isNotEmpty) {
        await _loadMyJourneyProgress(journeyIdForRefresh);
        if (!isClosed) update();
      }
      print(
        '[BreathingTimer] completion response '
        'isJourneyCompleted=$_isJourneyFullyCompleted '
        'lastCompletedAt=${completionTime?.toIso8601String() ?? "(null)"}',
      );
      unawaited(PlaybackAccessService.instance.reportJourneyOrRitualCompleted());
    } catch (_) {}
  }

  Future<void> _finishSessionAndShowCompletionPopup() async {
    if (!isHomeGuidedJourney) return;
    if (_isExiting || isClosed || _completionDialogShown) return;
    _sessionTimer?.cancel();
    _sessionTimer = null;
    _sessionSecondsRemaining = 0;
    try {
      await _audioPlayer.stop();
    } catch (_) {}
    isPlaying = false;
    final durationMs = _effectiveAudioDurationMs;
    if (durationMs > 0) {
      _audioPosition = Duration(milliseconds: durationMs);
    }
    if (!isClosed) update();
    if (_isExiting || isClosed) return;
    if (isHomeGuidedJourney) {
      await _completeJourneyDayIfNeeded();
      if (_isExiting || isClosed) return;
      _showCompletionPopupIfNeeded();
    } else {
      unawaited(PlaybackAccessService.instance.reportJourneyOrRitualCompleted());
    }
  }

  void _showTodayProgressCompletedPopup() {
    if (_completionDialogShown || isClosed) return;
    _completionDialogShown = true;
    _isExiting = true;
    if (!isClosed) update();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (isClosed) return;
      GlassActionDialog.show(
        title: "Today's Journey",
        message:
            "Today's journey progress is completed please come tomorrow",
        primaryText: 'OK',
        barrierDismissible: false,
        onPrimaryTap: () {
          Get.back<void>();
          Get.offAllNamed(AppRoutes.home);
        },
      );
    });
  }

  void _showCompletionPopupIfNeeded() {
    if (_completionDialogShown || _isExiting || isClosed) return;
    _completionDialogShown = true;
    final completionTitle = _isJourneyFullyCompleted
        ? 'Seven Nights of Better Sleep'
        : 'Session Complete';
    final buttonLabel = _goHomeOnCompletionTap ? 'Back to Home' : 'Continue';
    GlassActionDialog.show(
      title: completionTitle,
      message: 'Great job. You completed this breathing session.',
      primaryText: buttonLabel,
      onPrimaryTap: () {
        Get.back<void>();
        if (_goHomeOnCompletionTap) {
          Get.offAllNamed(AppRoutes.home);
        }
      },
    );
  }

  Future<void> _applyJourneyDay(List<JourneyDayItem> days) async {
    if (!isHomeGuidedJourney) return;
    final id = journeyId?.trim();
    if (id == null || id.isEmpty || _isExiting || isClosed) {
      print('[BreathingTimer] _applyJourneyDay skipped (no journeyId)');
      return;
    }

    var resolvedDays = days;
    if (resolvedDays.isEmpty) {
      print('[BreathingTimer] _applyJourneyDay: cache empty, refetching …');
      try {
        resolvedDays = await JourneyDayService.instance.fetchJourneyDays(id);
      } catch (e, st) {
        print('[BreathingTimer] _applyJourneyDay refetch error: $e\n$st');
      }
    }

    print(
      '[BreathingTimer] _applyJourneyDay: using ${resolvedDays.length} day(s)',
    );
    if (isClosed || resolvedDays.isEmpty) {
      print(
        '[BreathingTimer] _applyJourneyDay: no days '
        '(empty=${resolvedDays.isEmpty}, closed=$isClosed)',
      );
      return;
    }

    try {
      final sortedDays = List<JourneyDayItem>.from(resolvedDays)
        ..sort((a, b) => a.dayNumber.compareTo(b.dayNumber));
      final targetDay = journeyCurrentDay > 0 ? journeyCurrentDay : 1;
      JourneyDayItem? current;
      for (final day in sortedDays) {
        if (day.dayNumber == targetDay) {
          current = day;
          break;
        }
      }
      current ??= sortedDays.last;
      _currentDayNumber = current.dayNumber;
      sessionTitle = 'Guided Journey';
      _currentJourneyDayId = current.id.trim().isEmpty
          ? null
          : current.id.trim();
      flowIds = current.flowIds;
      _activeStep = current.firstPlayableStep;
      print(
        '[BreathingTimer] _applyJourneyDay: using day ${current.dayNumber} '
        'dayId=${_currentJourneyDayId ?? "(missing)"} '
        'hasPlayableAudioStep=${_activeStep != null}',
      );
    } catch (e, st) {
      print('[BreathingTimer] _applyJourneyDay error: $e\n$st');
    }
    if (!isClosed) {
      update();
    }
    if (_isExiting || isClosed) return;
    if (_activeStep != null) {
      await _startSessionAudio();
    } else if (_currentJourneyDayId != null &&
        _currentJourneyDayId!.trim().isNotEmpty &&
        id.isNotEmpty) {
      _scheduleSessionCompletionTimer();
    } else {
      print(
        '[BreathingTimer] _applyJourneyDay: no countdown '
        '(no playable audio step and no journey day id)',
      );
    }
  }

  void _scheduleSessionCompletionTimer() {
    if (!isHomeGuidedJourney || _isExiting || isClosed) return;
    _sessionTimer?.cancel();
    var remaining = _sessionCompletionDurationSeconds;
    _sessionSecondsRemaining = remaining;
    print('[BreathingTimer] session countdown: ${remaining}s remaining');
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (isClosed) {
        timer.cancel();
        _sessionTimer = null;
        _sessionSecondsRemaining = 0;
        return;
      }
      if (_isExiting) {
        timer.cancel();
        _sessionTimer = null;
        _sessionSecondsRemaining = 0;
        return;
      }
      remaining--;
      _sessionSecondsRemaining = remaining;
      if (!isClosed) update();
      if (remaining <= 0) {
        print(
          '[BreathingTimer] session countdown: 0 — completeDay + completion UI',
        );
        timer.cancel();
        _sessionTimer = null;
        unawaited(_finishSessionAndShowCompletionPopup());
        return;
      }
      print('[BreathingTimer] session countdown: ${remaining}s remaining');
    });
  }

  Future<void> _stopSessionAudio() async {
  _sessionTimer?.cancel();
  _sessionTimer = null;
  _sessionSecondsRemaining = 0;
  _audioPosition = Duration.zero;
  _audioDuration = null;

  try {
    await _audioPlayer.stop();
  } catch (_) {}

  isPlaying = false;
  if (!isClosed) update();
}

  Future<void> _configureSessionAudio() async {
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
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[BreathingTimer] audio session configure failed: $e');
      }
    }
  }

  Future<void> _waitUntilPlayerReady() async {
    if (_audioPlayer.processingState == ProcessingState.ready ||
        _audioPlayer.processingState == ProcessingState.completed) {
      return;
    }
    await _audioPlayer.processingStateStream.firstWhere(
      (state) =>
          state == ProcessingState.ready ||
          state == ProcessingState.completed,
    );
  }

  Future<void> _playJourneyAudioUrl(String url) async {
    await _configureSessionAudio();
    await _audioPlayer.setUrl(url);
    await _audioPlayer.setLoopMode(LoopMode.off);
    _audioPosition = Duration.zero;
    _audioDuration = null;
    try {
      await _audioPlayer.setSkipSilenceEnabled(true);
    } catch (_) {}
    await _waitUntilPlayerReady();
    if (_isExiting || isClosed) return;
    await _audioPlayer.play();
    isPlaying = true;
    if (!isClosed) update();
    if (kDebugMode) {
      debugPrint('[BreathingTimer] session audio playing url=$url');
    }
  }

  Future<void> stopEverythingForExit() async {
    if (_isExiting || isClosed) return;
    _isExiting = true;
    _completionDialogShown = true;
    await _stopSessionAudio();
  }

  Future<void> _startSessionAudio() async {
    final step = _activeStep;
    if (step == null || _isExiting || isClosed) return;

    await _stopSessionAudio();
    if (_isExiting || isClosed) return;

    final url = step.audio?.url.trim() ?? '';
    final fromJourney = journeyId != null && journeyId!.trim().isNotEmpty;

    if (url.isEmpty && !fromJourney) {
      print(
        '[BreathingTimer] no session countdown (no audio URL and not a journey)',
      );
      return;
    }

    if (isHomeGuidedJourney) {
      if (url.isEmpty) {
        _scheduleSessionCompletionTimer();
        return;
      }

      try {
        await _playJourneyAudioUrl(url);
      } catch (e, st) {
        if (kDebugMode) {
          debugPrint('[BreathingTimer] session audio failed: $e\n$st');
        }
        if (!isClosed) {
          AudioPlaybackFeedback.showLoadingSoundSnackbarUnlessCalmTab(activeTab);
        }
        if (!_isExiting && !isClosed) {
          _scheduleSessionCompletionTimer();
        }
      }
      return;
    }

    _scheduleSessionCompletionTimer();

    if (url.isNotEmpty) {
      try {
        await _configureSessionAudio();
        await _audioPlayer.setUrl(url);
        await _audioPlayer.setLoopMode(LoopMode.one);

        try {
          await _audioPlayer.setSkipSilenceEnabled(true);
        } catch (_) {}

        await _waitUntilPlayerReady();
        if (_isExiting || isClosed) return;
        await _audioPlayer.play();

        isPlaying = true;
        if (!isClosed) update();
      } catch (e, st) {
        if (kDebugMode) {
          debugPrint('[BreathingTimer] session audio failed: $e\n$st');
        }
        if (!isClosed) {
          AudioPlaybackFeedback.showLoadingSoundSnackbarUnlessCalmTab(activeTab);
        }
      }
    }
  }

  Future<void> _restartSessionAudio() async {
    if (_isExiting || isClosed) return;
    if (isHomeGuidedJourney) {
      _completionReported = false;
      _completionDialogShown = false;
    }
    await _stopSessionAudio();
    if (_isExiting || isClosed) return;
    await _startSessionAudio();
  }

  void restartPulse() {
    if (isClosed) return;
    pulseController
      ..reset()
      ..repeat();
    if (_activeStep != null) {
      unawaited(_restartSessionAudio());
    }
  }

  void skipSession() {
    if (isClosed) return;
    if (isHomeGuidedJourney) {
      unawaited(_skipGuidedJourneyDayAndExitHome());
      return;
    }
    unawaited(_stopSessionAudio());
    final ids = flowIds.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (ids.isNotEmpty) {
      Get.to(
        () => CalmFlowStepView(
          flowId: ids.first,
          fallbackTitle: 'Breathing Timer',
          fallbackContent: '',
          activeTab: activeTab,
        ),
      );
    } else {
      Get.back();
    }
  }

  Future<void> _skipGuidedJourneyDayAndExitHome() async {
    if (isClosed || _completionDialogShown) return;
    await _stopSessionAudio();
    if (isClosed) return;
    _isExiting = true;
    _showDaySkippedPopup();
  }

 /* void _showDaySkippedPopup() {
    if (isClosed) return;
    _completionDialogShown = true;
    final day = _currentDayNumber;
    final message = day > 0
        ? 'Day $day has been skipped.'
        : 'This day has been skipped.';
    GlassActionDialog.show(
      title: 'Day Skipped',
      message: message,
      primaryText: 'Back to Home',
      secondaryText: 'Exit',
      onPrimaryTap: () {
        Get.back<void>();
        Get.offAllNamed(AppRoutes.home);
      },
      onSecondaryTap: () {
        Get.back<void>();
        Get.offAllNamed(AppRoutes.home);
      },
    );
  }*/
  void _showDaySkippedPopup() {
    if (isClosed) return;
    _completionDialogShown = true;
    final day = _currentDayNumber;
    final message = day > 0
        ? 'Day $day has been skipped.'
        : 'This day has been skipped.';
    GlassActionDialog.show(
      title: 'Day Skipped',
      message: message,
      primaryText: 'Back to Home',
      onPrimaryTap: () {
        Get.back<void>();
        Get.offAllNamed(AppRoutes.home);
      },
    );
  }

  Future<void> stopAudioAndPopBack() async {
    if (isClosed) return;
    await stopEverythingForExit();
    if (!isClosed && (Get.key.currentState?.canPop() ?? false)) {
      Get.back<void>();
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _sessionTimer?.cancel();
    unawaited(_positionSub?.cancel());
    unawaited(_durationSub?.cancel());
    unawaited(_playerStateSub?.cancel());
    unawaited(_disposeAudio());
    pulseController.dispose();
    super.onClose();
  }

  Future<void> _disposeAudio() async {
    try {
      await _audioPlayer.stop();
    } catch (_) {}
    try {
      await _audioPlayer.dispose();
    } catch (_) {}
  }
}
