import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';

import '../../../app.dart';
import '../../../shared/services/audio_playback_feedback.dart';
import '../../../shared/services/playback_access_gate.dart';
import '../models/morning_audio_item.dart';
import '../services/home_morning_audio_service.dart';

/// Home screen horizontal "Your Sounds" strip playback.
class YourSoundsController extends GetxController with WidgetsBindingObserver {
  late final Future<List<MorningAudioItem>> itemsFuture;
  late final AudioPlayer player;
  StreamSubscription<PlayerState>? playerSub;
  String? activeId;
  String? loadingId;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    itemsFuture = HomeMorningAudioService.instance.fetchMorningAudio();
    player = AudioPlayer();
    playerSub = player.playerStateStream.listen((state) {
      if (isClosed) return;
      if (loadingId != null && state.playing) {
        loadingId = null;
      }
      update();
    });
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    playerSub?.cancel();
    unawaited(_disposePlayer());
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      unawaited(_disposePlayer());
    }
  }

  bool isLoadingItem(String id) => loadingId == id;

  /// Glow / selected ring — active tile once load finishes (see [isLoadingItem]).
  bool isSelectedItem(String id) => activeId == id && loadingId != id;

  Future<void> stopForNavigation() async {
    if (isClosed) return;
    loadingId = null;
    activeId = null;
    try {
      await player.stop();
    } catch (_) {}
    if (!isClosed) update();
  }

  static void stopPlaybackOnRouteChange(Routing? routing) {
    if (!Get.isRegistered<YourSoundsController>()) return;
    final route = routing?.current;
    if (route == null ||
        route == AppRoutes.home ||
        route == AppRoutes.calm ||
        route == AppRoutes.root) {
      return;
    }
    unawaited(Get.find<YourSoundsController>().stopForNavigation());
  }

  Future<void> _disposePlayer() async {
    try {
      await player.stop();
    } catch (_) {}
    try {
      await player.dispose();
    } catch (_) {}
  }

  Future<void> onTap(MorningAudioItem item) async {
    if (isClosed) return;
    if (PlaybackAccessGate.isSoundLocked(item.name)) {
      PlaybackAccessGate.openPaywall();
      return;
    }

    if (activeId == item.id || loadingId == item.id) {
      await stopForNavigation();
      return;
    }

    loadingId = item.id;
    activeId = item.id;
    update();

    try {
      await player.stop();
      await player.setUrl(item.audioUrl);
      await player.play();
    } catch (_) {
      activeId = null;
      AudioPlaybackFeedback.showLoadingSoundSnackbar();
    } finally {
      if (loadingId == item.id) {
        loadingId = null;
      }
      if (!isClosed) update();
    }
  }
}
