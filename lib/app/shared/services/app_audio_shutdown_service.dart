import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';

import '../../modules/calm/controllers/breathing_timer_controller.dart';
import '../../modules/calm/controllers/three_min_reset_controller.dart';
import '../../modules/morning/controllers/morning_controller.dart';
import '../../modules/morning/controllers/morning_full_controller.dart';
import '../../modules/sleep/controllers/sleep_sound_selection_controller.dart';
import '../../modules/sleep/controllers/sleep_view_controller.dart';
import '../../modules/home/controllers/your_sounds_controller.dart';

/// Stops every app-owned audio source (Flutter players, alarms, audio session).
class AppAudioShutdownService {
  AppAudioShutdownService._();

  static final Set<AudioPlayer> _trackedPlayers = <AudioPlayer>{};

  /// Wired from [PushNotificationService.init] to avoid import cycles.
  static Future<void> Function()? stopExternalAlarms;

  /// Registers [player] so [stopAllAppAudio] can stop it on app teardown.
  static AudioPlayer trackPlayer([AudioPlayer? player]) {
    final tracked = player ?? AudioPlayer();
    _trackedPlayers.add(tracked);
    return tracked;
  }

  static void untrackPlayer(AudioPlayer player) {
    _trackedPlayers.remove(player);
  }

  static Future<void> stopAllAppAudio({String reason = 'unknown'}) async {
    if (kDebugMode) {
      debugPrint('[AppAudioShutdown] stopAllAppAudio reason=$reason');
    }

    try {
      await stopExternalAlarms?.call();
    } catch (_) {}

    await _stopIfRegistered<SleepViewController>(
      (c) => c.stopSleepForNavigation(),
    );
    await _stopIfRegistered<MorningController>(
      (c) => c.stopAllMorningSounds(),
    );
    await _stopIfRegistered<YourSoundsController>(
      (c) => c.stopForNavigation(),
    );
    await _stopIfRegistered<MorningFullController>(
      (c) => c.stopPreviewPlayback(refreshUi: false),
    );
    await _stopIfRegistered<SleepSoundSelectionController>(
      (c) => c.stopPreviewPlayback(),
    );
    await _stopIfRegistered<BreathingTimerController>(
      (c) => c.stopEverythingForExit(),
    );
    await _stopIfRegistered<ThreeMinResetController>(
      (c) => c.stopAndDispose(),
    );

    for (final player in _trackedPlayers.toList()) {
      try {
        await player.stop();
      } catch (_) {}
    }

    try {
      final session = await AudioSession.instance;
      await session.setActive(false);
    } catch (_) {}
  }

  static Future<void> _stopIfRegistered<T>(
    Future<void> Function(T controller) stop,
  ) async {
    if (!Get.isRegistered<T>()) return;
    try {
      await stop(Get.find<T>());
    } catch (_) {}
  }
}
