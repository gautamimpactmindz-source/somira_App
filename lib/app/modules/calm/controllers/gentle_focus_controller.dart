import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';

import '../../../shared/animation/tab_breath_phase.dart';
import '../../../shared/services/audio_playback_feedback.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../models/calm_flow_item.dart';
import '../models/calm_flow_step.dart';
import '../services/calm_flow_service.dart';

class GentleFocusController extends GetxController
    with GetSingleTickerProviderStateMixin, WidgetsBindingObserver {
  GentleFocusController({
    required this.flowId,
    this.activeTab = AppBottomTab.calm,
  });

  final String? flowId;
  final AppBottomTab activeTab;
  CalmFlowStep? step;
  int selectedMinutes = 30;
  double sliderMinutes = 30.0;
  bool isPlaying = false;
  bool preparingPlayback = false;

  late final AudioPlayer _audioPlayer;
  StreamSubscription<PlayerState>? _playerSub;
  late final AnimationController pulseController;
  Timer? _stopTimer;
  bool _sessionActive = false;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _audioPlayer = AudioPlayer();
    _playerSub = _audioPlayer.playerStateStream.listen((state) {
      if (state.playing && preparingPlayback) {
        preparingPlayback = false;
      }
      if (isPlaying != state.playing) {
        isPlaying = state.playing;
      }
      if (_sessionActive &&
          !state.playing &&
          state.processingState == ProcessingState.completed) {
        unawaited(_resumeLoopPlayback());
      }
      if (!isClosed) {
        update();
      }
    });
    pulseController = AnimationController(
      vsync: this,
      duration: TabBreathPhase.cycleDuration,
    )..value = 0;
    _loadStep();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopTimer?.cancel();
    _resetPulse();
    unawaited(_playerSub?.cancel());
    unawaited(_disposeAudioPlayer());
    pulseController.dispose();
    super.onClose();
  }

  Future<void> _disposeAudioPlayer() async {
    try {
      await _audioPlayer.stop();
    } catch (_) {}
    try {
      await _audioPlayer.dispose();
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      unawaited(stopPlayback());
    }
  }

  Future<void> _loadStep() async {
    try {
      var id = flowId?.trim() ?? '';
      if (id.isEmpty) {
        final flows = await CalmFlowService.instance.fetchCalmFlows();
        CalmFlowItem? gentleFocus;
        for (final f in flows) {
          if (f.title.trim().toLowerCase() == 'gentle focus') {
            gentleFocus = f;
            break;
          }
        }
        if (gentleFocus == null || gentleFocus.id.isEmpty) {
          throw Exception('Gentle Focus flow not found.');
        }
        id = gentleFocus.id;
      }
      step = await CalmFlowService.instance.fetchFlowStep(id);
    } catch (_) {
      step = null;
    }
    update();
  }

  void selectPreset(int minutes) {
    selectedMinutes = minutes;
    sliderMinutes = minutes.toDouble();
    update();
  }

  Future<void> beginPlayback() async {
    if (isClosed) return;
    final current = step;
    if (current == null || current.audioUrl.isEmpty) return;

    final secondsToPlay = selectedMinutes * 60;
    if (secondsToPlay <= 0) return;

    _stopTimer?.cancel();
    try {
      preparingPlayback = true;
      isPlaying = false;
      _sessionActive = true;
      update();
      await _audioPlayer.stop();
      await _audioPlayer.setUrl(current.audioUrl);
      await _audioPlayer.setLoopMode(LoopMode.one);
      try {
        await _audioPlayer.setSkipSilenceEnabled(true);
      } catch (_) {}
      await _audioPlayer.play();
      pulseController.repeat();
      _stopTimer = Timer(Duration(seconds: secondsToPlay), () {
        unawaited(stopPlayback());
      });
    } catch (_) {
      _sessionActive = false;
      preparingPlayback = false;
      await stopPlayback();
      AudioPlaybackFeedback.showLoadingSoundSnackbarUnlessCalmTab(activeTab);
    }
  }

  Future<void> _resumeLoopPlayback() async {
    if (!_sessionActive || isClosed) return;
    try {
      await _audioPlayer.seek(Duration.zero);
      await _audioPlayer.setLoopMode(LoopMode.one);
      await _audioPlayer.play();
    } catch (_) {}
  }

  Future<void> stopPlayback() async {
    if (isClosed) return;
    _sessionActive = false;
    _stopTimer?.cancel();
    await _audioPlayer.stop();
    _resetPulse();
    preparingPlayback = false;
    isPlaying = false;
    if (!isClosed) {
      update();
    }
  }

  void _resetPulse() {
    try {
      pulseController.stop();
      pulseController.value = 0;
    } catch (_) {}
  }
}
