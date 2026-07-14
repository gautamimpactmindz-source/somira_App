import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';

import '../../../app.dart';
import '../../../shared/auth/auth_storage.dart';
import '../../../shared/services/playback_access_gate.dart';
import '../services/night_audio_service.dart';
import '../services/save_night_flow_service.dart';
import '../models/my_night_flow.dart';
import '../services/my_night_flow_service.dart';
import '../services/sleep_alarm_preferences.dart';
import '../../../shared/services/audio_playback_feedback.dart';
import '../../../shared/widgets/glass_action_dialog.dart';


class SoundChoice {
  const SoundChoice(
    this.id,
    this.label,
    this.wakeLabel,
    this.fallbackAsset,
    this.iconUrl,
    this.audioUrl,
  );

  final String id;
  final String label;
  final String wakeLabel;
  final String fallbackAsset;
  final String iconUrl;
  final String audioUrl;
}

const _nightSoundImageAssets = [
  'assets/images/nightOcean.png',
  'assets/images/nightRain.png',
  'assets/images/forestNight.png',
  'assets/images/breezeNight.png',
  'assets/images/fireNight.png',
  'assets/images/pinkNoiseNight.png',
];

class SleepSoundSelectionController extends GetxController
    with WidgetsBindingObserver {
  final selectedIndex = (-1).obs;
  final stayAllNight = true.obs;
  TimeOfDay? alarmTime;
  bool savingNightFlow = false;
  bool hasSelectedSound = false;
  bool hasSelectedBehaviour = false;
  /// True after [MyNightFlow] fetch finishes (avoids flashing current time).
  bool _alarmLoadedFromApi = false;

  late final Future<List<SoundChoice>> soundChoicesFuture;
  late final AudioPlayer _audioPlayer;
  StreamSubscription<PlayerState>? _playerStateSub;
  bool previewLoading = false;
  int? previewLoadingIndex;
  String? inlineMessage;
  bool inlineMessageIsError = false;
  int _previewRequestId = 0;

  MyNightFlow? nightFlow;
  bool nightFlowLoading = false;
  String? nightFlowError;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    soundChoicesFuture = _loadNightSounds();
    _audioPlayer = AudioPlayer();
    _playerStateSub = _audioPlayer.playerStateStream.listen((_) {
      update();
    });
  }

  /// Reload saved night flow each time the selection screen opens.
  Future<void> prepareForDisplay() {
    _prepareInFlight ??= _loadExistingAlarm().whenComplete(() {
      _prepareInFlight = null;
    });
    return _prepareInFlight!;
  }

  void resetAfterLogout() {
    alarmTime = null;
    _alarmLoadedFromApi = false;
    nightFlow = null;
    nightFlowError = null;
    nightFlowLoading = false;
    selectedIndex.value = -1;
    hasSelectedSound = false;
    hasSelectedBehaviour = false;
    if (!isClosed) update();
  }

  Future<void>? _prepareInFlight;

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _playerStateSub?.cancel();
    unawaited(_disposeAudioPlayer());
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      unawaited(_disposeAudioPlayer());
    }
  }

  Future<void> stopPreviewPlayback() async {
    _previewRequestId++;
    previewLoading = false;
    previewLoadingIndex = null;
    try {
      await _audioPlayer.stop();
    } catch (_) {}
    if (!isClosed) update();
  }

  Future<void> _loadExistingAlarm() async {
    nightFlowLoading = true;
    _alarmLoadedFromApi = false;
    if (!isClosed) update();

    try {
      final token = AuthStorage.instance.accessToken?.trim();
      final choices = await soundChoicesFuture;

      if (token == null || token.isEmpty) {
        return;
      }

      final flow = await MyNightFlowService.instance.fetch(token: token);
      if (flow == null) {
        selectedIndex.value = -1;
        hasSelectedSound = false;
        hasSelectedBehaviour = false;
        stayAllNight.value = true;
        alarmTime = null;
        nightFlow = null;
        return;
      }

      nightFlow = flow;

      if (flow.alarmTimeUtc != null) {
        final local = flow.alarmTimeUtc!.toLocal();
        alarmTime = TimeOfDay(hour: local.hour, minute: local.minute);
      } else {
        alarmTime = null;
      }

      final behaviour = flow.soundBehaviour?.trim() ?? '';
      if (behaviour.isNotEmpty) {
        hasSelectedBehaviour = true;
        stayAllNight.value = behaviour == _behaviourStayAllNight;
      } else {
        hasSelectedBehaviour = false;
        stayAllNight.value = true;
      }

      final selected = _resolveSavedSoundIndex(choices, flow);
      if (selected >= 0) {
        selectedIndex.value = selected;
        hasSelectedSound = true;
      } else {
        selectedIndex.value = -1;
        hasSelectedSound = false;
      }
    } catch (e) {
      debugPrint('Failed to load saved night flow: $e');
    } finally {
      nightFlowLoading = false;
      _alarmLoadedFromApi = true;
      if (!isClosed) update();
    }
  }

  int _resolveSavedSoundIndex(List<SoundChoice> choices, MyNightFlow flow) {
    if (choices.isEmpty) return -1;

    final soundId = flow.soundId?.trim();
    if (soundId != null && soundId.isNotEmpty) {
      final byId = choices.indexWhere((e) => e.id.trim() == soundId);
      if (byId >= 0) return byId;
    }

    final soundUrl = flow.soundUrl?.trim();
    if (soundUrl != null && soundUrl.isNotEmpty) {
      final byUrl = choices.indexWhere(
        (e) => e.audioUrl.trim() == soundUrl,
      );
      if (byUrl >= 0) return byUrl;
    }

    final soundName = flow.soundName?.trim().toLowerCase();
    if (soundName != null && soundName.isNotEmpty) {
      final byName = choices.indexWhere(
        (e) => e.label.trim().toLowerCase() == soundName,
      );
      if (byName >= 0) return byName;
    }

    return -1;
  }

  Future<void> _disposeAudioPlayer() async {
    try {
      await _audioPlayer.stop();
    } catch (_) {}
    try {
      await _audioPlayer.dispose();
    } catch (_) {}
  }

  bool get hasAlarmTimeSelected => alarmTime != null;

  String get formattedAlarmTime {
    if (!_alarmLoadedFromApi || alarmTime == null) {
      return '—';
    }
    final time = alarmTime!;
    final context = Get.context;
    if (context == null) {
      return '${time.hour}:${time.minute.toString().padLeft(2, '0')}';
    }
    return MaterialLocalizations.of(context).formatTimeOfDay(
      time,
      alwaysUse24HourFormat: false,
    );
  }

  String _wakeLabelFromName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Ocean';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  Future<List<SoundChoice>> _loadNightSounds() async {
    final items = await NightAudioService.instance.fetchNightAudio();
    return List<SoundChoice>.generate(items.length, (index) {
      final item = items[index];
      return SoundChoice(
        item.id,
        item.name,
        _wakeLabelFromName(item.name),
        _nightSoundImageAssets[index % _nightSoundImageAssets.length],
        item.audioIconUrl,
        item.audioUrl,
      );
    });
  }

  Future<void> onSoundTap(List<SoundChoice> choices, int index) async {
    if (isClosed) return;
    if (index < 0 || index >= choices.length) return;
    final choice = choices[index];
    if (PlaybackAccessGate.isSoundLocked(choice.label)) {
      PlaybackAccessGate.openPaywall();
      return;
    }
    final requestId = ++_previewRequestId;
    if (selectedIndex.value == index && _audioPlayer.playing) {
      await _audioPlayer.pause();
      update();
      return;
    }

    selectedIndex.value = index;
    hasSelectedSound = true;
    inlineMessage = null;
    inlineMessageIsError = false;
    previewLoading = true;
    previewLoadingIndex = index;
    update();
    try {
      await _audioPlayer.stop();
      if (requestId != _previewRequestId || isClosed) return;
      final playable = await NightAudioService.instance
          .resolvePlayablePathOrUrl(id: choice.id, remoteUrl: choice.audioUrl);
      if (requestId != _previewRequestId || isClosed) return;
      if (playable.startsWith('/')) {
        await _audioPlayer.setFilePath(playable);
      } else {
        await _audioPlayer.setUrl(playable);
      }
      if (requestId != _previewRequestId || isClosed) return;
      unawaited(_audioPlayer.play());
      if (requestId != _previewRequestId || isClosed) return;
      inlineMessage = null;
      inlineMessageIsError = false;
      if (!isClosed) {
        update();
      }
    } catch (e) {
      if (!isClosed && requestId == _previewRequestId) {
        inlineMessage = AudioPlaybackFeedback.loadingSoundMessage;
        inlineMessageIsError = true;
        debugPrint('[SleepSoundSelection] playback failed: $e');
      }
    } finally {
      if (requestId == _previewRequestId) {
        previewLoading = false;
        previewLoadingIndex = null;
      }
      if (!isClosed && requestId == _previewRequestId) {
        update();
      }
    }
  }

  static const _behaviourStayAllNight = 'Stay all night';
  static const _behaviourFadeAfterSleep = 'Fade after sleep';

  String get _soundBehaviourApi =>
      stayAllNight.value ? _behaviourStayAllNight : _behaviourFadeAfterSleep;

  void onBehaviourSelected(bool stayAllNightValue) {
    stayAllNight.value = stayAllNightValue;
    hasSelectedBehaviour = true;
    update();
  }

  String? _missingNightFlowSelectionMessage() {
    final missing = <String>[];
    if (!hasSelectedSound) missing.add('a sound');
    if (!hasSelectedBehaviour) missing.add('sound behaviour');
    if (!hasAlarmTimeSelected) missing.add('wake-up time');
    if (missing.isEmpty) return null;

    final list = _joinWithAnd(missing);
    return 'Please select $list before continuing.';
  }

  String _joinWithAnd(List<String> items) {
    if (items.length == 1) return items.first;
    if (items.length == 2) return '${items[0]} and ${items[1]}';
    return '${items.sublist(0, items.length - 1).join(', ')}, and ${items.last}';
  }

  void _showIncompleteSelectionPopup(String message) {
    GlassActionDialog.show(
      title: 'Almost there',
      message: message,
      primaryText: 'OK',
      onPrimaryTap: () => Get.back<void>(),
    );
  }

  void _showLoginRequiredPopup() {
    GlassActionDialog.show(
      title: 'Login Required',
      message: 'Please sign in to save your night flow.',
      primaryText: 'Login',
      secondaryText: 'Not now',
      onPrimaryTap: () {
        Get.back<void>();
        Get.toNamed(AppRoutes.onboardingLogin);
      },
      onSecondaryTap: () => Get.back<void>(),
    );
  }

  DateTime _nextAlarmUtc() {
    final time = alarmTime ?? TimeOfDay.now();
    final now = DateTime.now();
    var local = DateTime(
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (!local.isAfter(now)) {
      local = local.add(const Duration(days: 1));
    }
    return local.toUtc();
  }

  Future<void> pickAlarmTime(BuildContext context) async {
    if (!AuthStorage.instance.isLoggedIn) {
      _showLoginRequiredPopup();
      return;
    }

    final picked = await showTimePicker(
      context: context,
      initialTime: alarmTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.dark(
              primary: const Color(0xFF9B7ED9),
              surface: const Color(0xFF1E1A3D),
              onSurface: Colors.white,
            ),
            timePickerTheme: TimePickerThemeData(
              backgroundColor: const Color(0xFF1E1A3D),
              hourMinuteTextColor: Colors.white,
              dialHandColor: const Color(0xFF9B7ED9),
              dialBackgroundColor: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      alarmTime = picked;
      update();
    }
  }

  Future<void> submitNightFlow() async {
    if (savingNightFlow) return;

    final token = AuthStorage.instance.accessToken?.trim();
    if (token == null || token.isEmpty) {
      _showLoginRequiredPopup();
      return;
    }

    List<SoundChoice> choices;
    try {
      choices = await soundChoicesFuture;
    } catch (_) {
      inlineMessage = 'Sounds are still loading. Try again in a moment.';
      inlineMessageIsError = true;
      update();
      return;
    }
    if (choices.isEmpty) {
      inlineMessage = 'No sounds available to save.';
      inlineMessageIsError = true;
      update();
      return;
    }

    if (AuthStorage.instance.isSubscriptionRestricted &&
        AuthStorage.instance.hasSetAlarmOnce) {
      _showSubscriptionRequiredPopup();
      return;
    }

    final selectionMessage = _missingNightFlowSelectionMessage();
    if (selectionMessage != null) {
      _showIncompleteSelectionPopup(selectionMessage);
      return;
    }

    final idx = selectedIndex.value;
    if (idx < 0 || idx >= choices.length) {
      _showIncompleteSelectionPopup('Please select a sound before continuing.');
      return;
    }
    if (PlaybackAccessGate.isSoundLocked(choices[idx].label)) {
      PlaybackAccessGate.openPaywall();
      return;
    }
    final soundId = choices[idx].id;
    if (soundId.isEmpty) {
      inlineMessage = 'Invalid sound selection.';
      inlineMessageIsError = true;
      update();
      return;
    }

    savingNightFlow = true;
    update();
    try {
      await SaveNightFlowService.instance.save(
        token: token,
        soundId: soundId,
        soundBehaviour: _soundBehaviourApi,
        alarmTimeUtc: _nextAlarmUtc(),
      );
      if (alarmTime != null) {
        await SleepAlarmPreferences.saveLocalTime(alarmTime!);
      }
      if (AuthStorage.instance.isSubscriptionRestricted) {
        await AuthStorage.instance.markAlarmSetOnce();
      }
      inlineMessage = null;
      inlineMessageIsError = false;
      Get.back<void>();
    } catch (e) {
      inlineMessage = e.toString().replaceFirst('Exception: ', '');
      inlineMessageIsError = true;
    } finally {
      savingNightFlow = false;
      update();
    }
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
