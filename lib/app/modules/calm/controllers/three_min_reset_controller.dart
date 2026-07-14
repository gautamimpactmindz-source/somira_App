import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';

import '../models/calm_audio_item.dart';
import '../models/calm_flow_step.dart';
import '../services/calm_audio_service.dart';
import '../services/calm_flow_service.dart';
import '../../../shared/services/audio_playback_feedback.dart';
import '../../../shared/services/playback_access_service.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../../../shared/widgets/glass_action_dialog.dart';


class ThreeMinResetController extends GetxController
    with WidgetsBindingObserver {
  ThreeMinResetController({
    this.activeTab = AppBottomTab.discover,
    this.flowId,
  });

  final AppBottomTab activeTab;
  final String? flowId;
  late final AudioPlayer _player;
  StreamSubscription<PlayerState>? _stateSub;
  String? _loadedUrl;
  bool? _optimisticPlaying;

  CalmAudioItem? item;
  bool loading = true;
  bool preparingPlayback = false;
  String? error;

  bool get isPlaying => _optimisticPlaying ?? _player.playing;

  Timer? _completionTimer;
  bool sessionCompleted = false;
  bool _isExiting = false;
  bool _completionDialogShown = false;
  bool _screenVisible = true;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _player = AudioPlayer();
    _stateSub = _player.playerStateStream.listen((_) {
      if (_player.playing && preparingPlayback) {
        preparingPlayback = false;
      }
      _optimisticPlaying = null;
      if (!isClosed) {
        update();
      }
    });
    unawaited(_load());
  }

  Future<void> stopAndDispose() async {
    await prepareForExit();
    await _disposePlayer();
  }

  /// Call before leaving the screen (back, tab switch, another route on top).
  Future<void> prepareForExit() async {
    if (_isExiting || isClosed) return;
    _isExiting = true;
    _completionTimer?.cancel();
    _completionTimer = null;
    try {
      if (_player.playing) {
        await _player.pause();
      }
    } catch (_) {}
    _optimisticPlaying = false;
    if (!isClosed) {
      update();
    }
  }

  void onScreenObscured() {
    if (_isExiting || isClosed) return;
    _screenVisible = false;
    _completionTimer?.cancel();
    _completionTimer = null;
    if (_player.playing) {
      unawaited(_pausePlayback());
    }
  }

  void onScreenVisible() {
    if (_isExiting || isClosed) return;
    _screenVisible = true;
  }

  Future<void> _pausePlayback() async {
    _optimisticPlaying = false;
    if (!isClosed) {
      update();
    }
    try {
      await _player.pause();
    } catch (_) {}
    if (!isClosed) {
      update();
    }
  }

  Future<void> _load() async {
    loading = true;
    error = null;
    update();
    try {
      item = await _loadAudioItem();
      error = null;
    } catch (e) {
      item = null;
      error = e.toString();
    } finally {
      loading = false;
      if (!isClosed) {
        update();
      }
    }
  }

  Future<CalmAudioItem> _loadAudioItem() async {
    final id = flowId?.trim();
    if (id != null && id.isNotEmpty) {
      return _itemFromFlowStep(await CalmFlowService.instance.fetchFlowStep(id));
    }

    final resolvedId = await _resolveThreeMinResetFlowId();
    if (resolvedId != null) {
      return _itemFromFlowStep(
        await CalmFlowService.instance.fetchFlowStep(resolvedId),
      );
    }

    return CalmAudioService.instance.fetchCalmAudio();
  }

  CalmAudioItem _itemFromFlowStep(CalmFlowStep step) {
    final duration = step.durationSeconds > 0 ? step.durationSeconds : 180;
    return CalmAudioItem(
      id: step.id,
      name: step.title,
      audioUrl: step.audioUrl,
      durationSeconds: duration,
    );
  }

  Future<String?> _resolveThreeMinResetFlowId() async {
    try {
      final flows = await CalmFlowService.instance.fetchCalmFlows();
      for (final flow in flows) {
        if (flow.title.trim().toLowerCase() == '3-minute reset' &&
            flow.id.trim().isNotEmpty) {
          return flow.id.trim();
        }
      }
    } catch (_) {}
    return null;
  }

  int get _sessionDurationSeconds {
    final seconds = item?.durationSeconds ?? 0;
    return seconds > 0 ? seconds : 180;
  }

  Future<void> retry() => _load();

  Future<void> beginOrStop() async {
    final url = item?.audioUrl ?? '';
    if (url.isEmpty) return;

    try {
      if (_player.playing) {
  _completionTimer?.cancel();

  _optimisticPlaying = false;
  if (!isClosed) {
    update();
  }

  await _player.pause();

  if (!isClosed) {
    update();
  }

  return;
}
      preparingPlayback = true;
      if (!isClosed) {
        update();
      }
      if (_loadedUrl != url) {
        await _player.setUrl(url);
        await _player.setLoopMode(LoopMode.one);
        _loadedUrl = url;
      }

      sessionCompleted = false;
      _completionDialogShown = false;
      _isExiting = false;

      _optimisticPlaying = true;
if (!isClosed) {
  update();
}

_startCompletionTimer();

unawaited(_player.play());

if (!isClosed) {
  update();
}
    } catch (_) {
      _optimisticPlaying = false;
      if (!isClosed) {
        AudioPlaybackFeedback.showLoadingSoundSnackbarUnlessCalmTab(activeTab);
        update();
      }
    } finally {
      preparingPlayback = false;
      if (!isClosed) {
        update();
      }
    }
  }

  @override
  void onClose() {
    _isExiting = true;
    _completionTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  unawaited(_stateSub?.cancel());
  unawaited(_disposePlayer());
  super.onClose();
}

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      unawaited(_disposePlayer());
    }
  }

  Future<void> _disposePlayer() async {
    try {
      await _player.stop();
    } catch (_) {}
    try {
      await _player.dispose();
    } catch (_) {}
  }

  void _startCompletionTimer() {
    if (_isExiting || isClosed || !_screenVisible) return;
    _completionTimer?.cancel();

    _completionTimer = Timer(
      Duration(seconds: _sessionDurationSeconds),
      () async {
        if (_isExiting || isClosed || !_screenVisible) return;
        try {
          await _player.stop();
        } catch (_) {}

        sessionCompleted = true;
        _optimisticPlaying = false;

        if (!isClosed) {
          update();
        }
        unawaited(PlaybackAccessService.instance.reportJourneyOrRitualCompleted());
        _showSessionCompleteDialogIfNeeded();
      },
    );
  }

  void _showSessionCompleteDialogIfNeeded() {
    if (_completionDialogShown ||
        _isExiting ||
        isClosed ||
        !_screenVisible) {
      return;
    }
    _completionDialogShown = true;
    GlassActionDialog.show(
      title: 'Session Complete',
      message: 'You have completed your 3-minute reset.',
      primaryText: 'OK',
      onPrimaryTap: () {
        Get.back<void>();
        if (Get.key.currentState?.canPop() ?? false) {
          Get.back<void>();
        }
      },
    );
  }
}
