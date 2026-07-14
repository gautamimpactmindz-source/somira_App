import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';

import '../../../shared/auth/auth_storage.dart';
import '../../../shared/services/app_feedback.dart';
import '../../../shared/services/playback_access_gate.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../../home/models/morning_audio_item.dart';
import '../../home/services/home_morning_audio_service.dart';
import '../../tabs/views/tabs_root_view.dart';
import '../models/morning_ritual_option.dart';
import '../models/morning_session_option.dart';
import '../services/morning_rituals_service.dart';
import '../services/morning_session_service.dart';
import '../services/save_morning_flow_service.dart';
import 'morning_controller.dart';

class MorningFullController extends GetxController with WidgetsBindingObserver {
  static const _imageCycle = [
    'assets/images/mOcean.png',
    'assets/images/mRain.png',
    'assets/images/mForest.png',
    'assets/images/mBreeze.png',
    'assets/images/mFire.png',
    'assets/images/mPinkNoise.png',
  ];

  List<MorningSessionOption> sessions = [];
  bool loadingSessions = true;
  String? sessionsError;

  List<MorningAudioItem> morningSounds = [];
  bool loadingSounds = true;
  String? soundsError;
  List<MorningRitualOption> ritualOptions = [];
  bool loadingRituals = true;
  String? ritualsError;

  int selectedSoundIndex = 0;
  int selectedDurationIndex = 0;
  int selectedPractiseIndex = 0;
  bool isSaving = false;

  late final AudioPlayer _previewPlayer;
  StreamSubscription<PlayerState>? _previewPlayerSub;
  String? _playingSoundId;
  String? loadingSoundId;

  String? _initialSoundId;
  String? _initialRiseStyleId;
  String? _initialPractise;
  bool _initialArgsApplied = false;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _readInitialArgs();
    _previewPlayer = AudioPlayer();
    _previewPlayerSub = _previewPlayer.playerStateStream.listen((state) {
      if (isClosed) return;
      if (loadingSoundId != null && state.playing) {
        loadingSoundId = null;
      }
      update();
    });
    unawaited(_loadRituals());
    unawaited(_loadSounds());
    unawaited(_loadSessions());
  }

  void _readInitialArgs() {
    final args = Get.arguments;
    if (args is! Map) return;
    final soundIdRaw = args['soundId']?.toString().trim();
    final riseStyleIdRaw = args['riseStyleId']?.toString().trim();
    final practiseRaw = args['practise']?.toString().trim();

    if (soundIdRaw != null && soundIdRaw.isNotEmpty) {
      _initialSoundId = soundIdRaw;
    }
    if (riseStyleIdRaw != null && riseStyleIdRaw.isNotEmpty) {
      _initialRiseStyleId = riseStyleIdRaw;
    }
    if (practiseRaw != null && practiseRaw.isNotEmpty) {
      _initialPractise = practiseRaw;
    }
  }

  void _applyInitialSelectionsIfPossible() {
    if (_initialArgsApplied) return;

    if (_initialSoundId != null && morningSounds.isNotEmpty) {
      final idx = morningSounds.indexWhere((s) => s.id == _initialSoundId);
      if (idx >= 0) {
        selectedSoundIndex = idx;
      }
    }
    if (_initialRiseStyleId != null && sessions.isNotEmpty) {
      final idx = sessions.indexWhere((s) => s.id == _initialRiseStyleId);
      if (idx >= 0) {
        selectedDurationIndex = idx;
      }
    }
    if (_initialPractise != null &&
        _initialPractise!.isNotEmpty &&
        ritualOptions.isNotEmpty) {
      final lower = _initialPractise!.toLowerCase();
      for (var i = 0; i < ritualOptions.length; i++) {
        final ritual = ritualOptions[i];
        if (ritual.name.toLowerCase() == lower || ritual.id.toLowerCase() == lower) {
          selectedPractiseIndex = i;
          break;
        }
      }
    }

    _initialArgsApplied = true;
  }

  Future<void> onSoundCircleTap(int index) async {
    if (index < 0 || index >= morningSounds.length) return;
    selectedSoundIndex = index;
    final item = morningSounds[index];
    final url = item.audioUrl.trim();
    if (url.isEmpty) {
      if (!isClosed) {
        update();
      }
      return;
    }
    if (isClosed) return;

    if (_playingSoundId == item.id || loadingSoundId == item.id) {
      await stopPreviewPlayback();
      return;
    }

    loadingSoundId = item.id;
    _playingSoundId = item.id;
    update();

    try {
      await _previewPlayer.stop();
      await _previewPlayer.setUrl(url);
      await _previewPlayer.play();
    } catch (_) {
      _playingSoundId = null;
    } finally {
      if (loadingSoundId == item.id) {
        loadingSoundId = null;
      }
      if (!isClosed) {
        update();
      }
    }
  }

  Future<void> _loadSessions() async {
    loadingSessions = true;
    sessionsError = null;
    update();
    try {
      final token = AuthStorage.instance.accessToken?.trim();
      sessions = await MorningSessionService.instance.fetchSessions(
        token: token,
      );
      sessionsError = null;
      if (sessions.isNotEmpty) {
        selectedDurationIndex = selectedDurationIndex.clamp(
          0,
          sessions.length - 1,
        );
        _applyInitialSelectionsIfPossible();
      } else {
        selectedDurationIndex = 0;
      }
    } catch (e) {
      sessions = [];
      sessionsError = e.toString();
      selectedDurationIndex = 0;
    } finally {
      loadingSessions = false;
      if (!isClosed) {
        update();
      }
    }
  }

  Future<void> _loadSounds() async {
    loadingSounds = true;
    soundsError = null;
    update();
    try {
      morningSounds = await HomeMorningAudioService.instance
          .fetchMorningAudio();
      soundsError = null;
      if (morningSounds.isNotEmpty) {
        selectedSoundIndex = selectedSoundIndex.clamp(
          0,
          morningSounds.length - 1,
        );
        _applyInitialSelectionsIfPossible();
      } else {
        selectedSoundIndex = 0;
      }
    } catch (e) {
      morningSounds = [];
      soundsError = e.toString();
      selectedSoundIndex = 0;
    } finally {
      loadingSounds = false;
      if (!isClosed) {
        update();
      }
    }
  }

  Future<void> _loadRituals() async {
    loadingRituals = true;
    ritualsError = null;
    update();
    try {
      ritualOptions = await MorningRitualsService.instance.fetchRituals();
      ritualsError = null;
      if (ritualOptions.isNotEmpty) {
        selectedPractiseIndex = selectedPractiseIndex.clamp(
          0,
          ritualOptions.length - 1,
        );
        _applyInitialSelectionsIfPossible();
      } else {
        selectedPractiseIndex = 0;
      }
    } catch (e) {
      ritualOptions = [];
      ritualsError = e.toString();
      selectedPractiseIndex = 0;
    } finally {
      loadingRituals = false;
      if (!isClosed) {
        update();
      }
    }
  }

  String imageAssetForIndex(int index) =>
      _imageCycle[index % _imageCycle.length];

  void selectDuration(int i) {
    if (i < 0 || i >= sessions.length) return;
    selectedDurationIndex = i;
    update();
  }

  void selectPractise(int i) {
    if (i < 0 || i >= ritualOptions.length) return;
    selectedPractiseIndex = i;
    update();
  }

  MorningAudioItem? get selectedSound =>
      morningSounds.isEmpty ? null : morningSounds[selectedSoundIndex];

  MorningSessionOption? get selectedRiseStyle =>
      sessions.isEmpty ? null : sessions[selectedDurationIndex];

  String get selectedPractise =>
      ritualOptions.isEmpty ? '' : ritualOptions[selectedPractiseIndex].name;
  String get selectedPractiseId =>
      ritualOptions.isEmpty ? '' : ritualOptions[selectedPractiseIndex].id.trim();
  MorningRitualOption? get selectedRitual =>
      ritualOptions.isEmpty ? null : ritualOptions[selectedPractiseIndex];

  Future<void> saveMorningRitual() async {
    if (isSaving) return;
    final token = AuthStorage.instance.accessToken?.trim();
    if (token == null || token.isEmpty) {
      AppFeedback.showMessage(
        title: 'Morning',
        message: 'Please sign in to save your morning ritual.',
      );
      return;
    }

    final durationMinutes = selectedRiseStyle?.durationMinutes ?? 0;
    final ritual = selectedRitual;
    final useLongSound = durationMinutes == 10;
    final rawPracticeSound = useLongSound
        ? (ritual?.longSoundId.trim() ?? '')
        : (ritual?.shortSoundId.trim() ?? '');
    final practiceSoundId = _extractObjectId(rawPracticeSound);
    final sound = _extractObjectId(selectedSound?.id ?? '');
    debugPrint(
      '[MorningSave] sending sound=$sound and ${useLongSound ? 'long' : 'short'} practice sound=$practiceSoundId',
    );
    final riseStyle = selectedRiseStyle?.id.trim() ?? '';
    final practiceId = selectedPractiseId;
    if (sound.isEmpty ||
        practiceSoundId.isEmpty ||
        riseStyle.isEmpty ||
        practiceId.isEmpty) {
      AppFeedback.showMessage(
        title: 'Morning',
        message: 'Choose sound, practice, and rise style first.',
      );
      return;
    }

    if (PlaybackAccessGate.isSoundLocked(selectedSound?.name)) {
      PlaybackAccessGate.openPaywall();
      return;
    }

    isSaving = true;
    update();
    try {
      await SaveMorningFlowService.instance.save(
        token: token,
        sound: sound,
        practiceId: practiceId,
        practiceSoundId: practiceSoundId,
        riseStyle: riseStyle,
      );
      if (!isClosed) {
        if (Get.isRegistered<MorningController>()) {
          final c = Get.find<MorningController>();
          unawaited(c.refreshMorningFlow());
        }
        await stopPreviewPlayback();
        AppFeedback.showMessage(
          title: 'Morning',
          message: 'Morning ritual saved.',
          onPrimaryTap: () {
            Get.back<void>();
            Get.offAll(
              () => TabsRootView(initialTab: AppBottomTab.morning),
            );
          },
        );
      }
    } catch (e) {
      if (!isClosed) {
        AppFeedback.showMessage(
          title: 'Morning',
          message: e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      isSaving = false;
      if (!isClosed) {
        update();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      unawaited(_disposePreviewPlayer());
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _previewPlayerSub?.cancel();
    unawaited(stopPreviewPlayback(refreshUi: false));
    unawaited(_disposePreviewPlayer());
    super.onClose();
  }

  Future<void> stopPreviewPlayback({bool refreshUi = true}) async {
    loadingSoundId = null;
    _playingSoundId = null;
    try {
      await _previewPlayer.stop();
    } catch (_) {}
    if (refreshUi && !isClosed) {
      update();
    }
  }

  Future<void> _disposePreviewPlayer() async {
    try {
      await _previewPlayer.stop();
    } catch (_) {}
    try {
      await _previewPlayer.dispose();
    } catch (_) {}
  }

  String _extractObjectId(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final match = RegExp(r'[a-fA-F0-9]{24}').firstMatch(trimmed);
    if (match != null) {
      return match.group(0) ?? '';
    }
    return trimmed;
  }
}
