import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';

import '../../../app.dart';
import '../../../shared/auth/auth_storage.dart';
import '../../../shared/animation/tab_breath_phase.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../../../shared/widgets/night_sphere_breathing_orb.dart';
import '../../tabs/views/tabs_root_view.dart';
import '../models/night_audio_item.dart';
import '../services/night_audio_service.dart';
import '../services/save_night_flow_service.dart';
import '../services/sleep_alarm_preferences.dart';
import '../../../shared/services/audio_playback_feedback.dart';
import '../../../shared/services/app_feedback.dart';
import '../../../shared/services/playback_access_gate.dart';
import '../../../shared/widgets/glass_action_dialog.dart';

class SleepSpaceSelectionController extends GetxController
    with WidgetsBindingObserver {
  int selectedSpace = 0;
  bool stayAllNight = true;

  bool loadingSounds = true;
  String? soundsError;
  List<NightAudioItem> nightSounds = [];

  late TimeOfDay alarmTime;
  bool savingNightFlow = false;

  late final AudioPlayer _previewPlayer;
  StreamSubscription<PlayerState>? _playerStateSub;

  static const _behaviourStayAllNight = 'Stay all night';
  static const _behaviourFadeAfterSleep = 'Fade after sleep';

  String get _soundBehaviourApi =>
      stayAllNight ? _behaviourStayAllNight : _behaviourFadeAfterSleep;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    final now = DateTime.now();
    alarmTime = TimeOfDay(hour: now.hour, minute: now.minute);
    _previewPlayer = AudioPlayer();
    _playerStateSub = _previewPlayer.playerStateStream.listen((_) {
      update();
    });
    unawaited(_loadNightSounds());
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _playerStateSub?.cancel();
    unawaited(_disposePreview());
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      unawaited(_disposePreview());
    }
  }

  Future<void> _disposePreview() async {
    try {
      await _previewPlayer.stop();
    } catch (_) {}
    try {
      await _previewPlayer.dispose();
    } catch (_) {}
  }

  Future<void> _loadNightSounds() async {
    loadingSounds = true;
    soundsError = null;
    update();
    try {
      nightSounds = await NightAudioService.instance.fetchNightAudio();
      soundsError = null;
      if (nightSounds.isEmpty) {
        soundsError = 'No sounds available.';
      } else {
        selectedSpace = selectedSpace.clamp(0, nightSounds.length - 1);
      }
    } catch (e) {
      nightSounds = [];
      soundsError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      loadingSounds = false;
      if (!isClosed) update();
    }
  }

  /// Selects the sound and previews it (same interaction pattern as sleep sound selection).
  Future<void> selectSpace(int index) async {
    if (index < 0 || index >= nightSounds.length) return;
    final item = nightSounds[index];
    final url = item.audioUrl.trim();

    if (selectedSpace == index && _previewPlayer.playing) {
      try {
        await _previewPlayer.pause();
      } catch (_) {}
      update();
      return;
    }

    selectedSpace = index;
    update();

    if (url.isEmpty) {
      AppFeedback.showMessage(
        title: 'Sleep',
        message: 'No audio URL for this sound.',
      );
      return;
    }
    try {
      await _previewPlayer.setUrl(url);
      await _previewPlayer.play();
      if (!isClosed) update();
    } catch (_) {
      if (!isClosed) {
        AudioPlaybackFeedback.showLoadingSoundSnackbar();
      }
    }
  }

  void setStayAllNight(bool v) {
    stayAllNight = v;
    update();
  }

  DateTime _nextAlarmUtc() {
    final now = DateTime.now();
    var local = DateTime(
      now.year,
      now.month,
      now.day,
      alarmTime.hour,
      alarmTime.minute,
    );
    if (!local.isAfter(now)) {
      local = local.add(const Duration(days: 1));
    }
    return local.toUtc();
  }

  Future<void> submitNightFlow() async {
    if (savingNightFlow || loadingSounds) return;
    if (nightSounds.isEmpty) {
      AppFeedback.showMessage(
        title: 'Sleep',
        message: 'No sounds available to save.',
      );
      return;
    }

    final token = AuthStorage.instance.accessToken?.trim();
    if (token == null || token.isEmpty) {
      _showLoginRequiredPopup();
      return;
    }

    final idx = selectedSpace.clamp(0, nightSounds.length - 1);
    final soundId = nightSounds[idx].id.trim();
    if (soundId.isEmpty) {
      AppFeedback.showMessage(
        title: 'Sleep',
        message: 'Invalid sound selection.',
      );
      return;
    }

    if (PlaybackAccessGate.isSoundLocked(nightSounds[idx].name)) {
      PlaybackAccessGate.openPaywall();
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
      await SleepAlarmPreferences.saveLocalTime(alarmTime);
      Get.back<void>();
      AppFeedback.showMessage(
        title: 'Sleep',
        message: 'Your night flow was saved.',
      );
    } catch (e) {
      AppFeedback.showMessage(
        title: 'Sleep',
        message: e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      savingNightFlow = false;
      if (!isClosed) update();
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
}

class SleepSpaceSelectionView extends StatelessWidget {
  const SleepSpaceSelectionView({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<SleepSpaceSelectionController>(
      builder: (controller) => LayoutBuilder(
        builder: (context, constraints) {
        final widthScale = constraints.maxWidth / 375.0;
        final heightScale = constraints.maxHeight / 812.0;
        final nightSphereSide =
            350 * widthScale * TabBreathPhase.layoutSizeBoost;

        return Scaffold(
          body: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/images/nightbck.png',
                  fit: BoxFit.cover,
                ),
              ),
              SafeArea(
                top: false,
                left: false,
                right: false,
                bottom: false,
                child: Stack(
                  children: [
                    Positioned(
                      top: 66 * heightScale,
                      left: 22 * widthScale,
                      child: _BackCircleButton(
                        widthScale: widthScale,
                        onTap: Get.back,
                      ),
                    ),
                    Positioned(
                      top: 100 * heightScale,
                      left: 24 * widthScale,
                      right: 24 * widthScale,
                      child: Text(
                        "Choose the space\nyou’d like to fall sleep",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 22 * widthScale,
                          fontWeight: FontWeight.w700,
                          height: 1.18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 120 * heightScale,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: NightSphereBreathingOrb(
                          diameter: nightSphereSide,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 425 * heightScale,
                      left: 15 * widthScale,
                      right: 15 * widthScale,
                      child: _SoundChipsRow(
                        controller: controller,
                        widthScale: widthScale,
                      ),
                    ),
                    Positioned(
                      top: 480 * heightScale,
                      left: 20 * widthScale,
                      right: 20 * widthScale,
                      child: _GlowDivider(widthScale: widthScale),
                    ),
                    Positioned(
                      top: 490 * heightScale,
                      left: 0,
                      right: 0,
                      child: Text(
                        'Sound Duration',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 16 * widthScale,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 530 * heightScale,
                      left: 24 * widthScale,
                      right: 24 * widthScale,
                      child: _DurationToggle(
                        widthScale: widthScale,
                        heightScale: heightScale,
                        stayAllNight: controller.stayAllNight,
                        onChanged: controller.setStayAllNight,
                      ),
                    ),
                    Positioned(
                      top: 600 * heightScale,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: _PrimaryActionButton(
                          widthScale: widthScale,
                          heightScale: heightScale,
                          text: controller.savingNightFlow
                              ? 'Saving…'
                              : 'Save Morning Ritual',
                          enabled: !controller.loadingSounds &&
                              !controller.savingNightFlow &&
                              controller.nightSounds.isNotEmpty,
                          onTap: () =>
                              unawaited(controller.submitNightFlow()),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0 * widthScale,
                      right: 0 * widthScale,
                      bottom: 0 * heightScale,
                      child: AppBottomNavBar(
                        activeTab: AppBottomTab.sleep,
                        onTabSelected: (tab) {
                          Get.off(() => TabsRootView(initialTab: tab));
                        },
                        widthScale: widthScale,
                        heightScale: heightScale,
                        backgroundAsset: 'assets/images/nightTabBck.png',
                        backgroundColor: null,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
        },
      ),
    );
  }
}

class _SoundChipsRow extends StatelessWidget {
  const _SoundChipsRow({
    required this.controller,
    required this.widthScale,
  });

  final SleepSpaceSelectionController controller;
  final double widthScale;

  @override
  Widget build(BuildContext context) {
    if (controller.loadingSounds) {
      return SizedBox(
        height: 44 * widthScale,
        child: const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xCCFFFFFF),
            ),
          ),
        ),
      );
    }
    if (controller.soundsError != null) {
      return Text(
        controller.soundsError!,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12 * widthScale,
          color: Colors.white.withValues(alpha: 0.85),
        ),
      );
    }
    final sounds = controller.nightSounds;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(sounds.length, (i) {
          final active = i == controller.selectedSpace;
          final raw = sounds[i].name.trim();
          final label = raw.isEmpty ? 'Sound' : raw;
          return Padding(
            padding: EdgeInsets.only(right: 10 * widthScale),
            child: _SpaceChip(
              label: label,
              active: active,
              widthScale: widthScale,
              onTap: () => unawaited(controller.selectSpace(i)),
            ),
          );
        }),
      ),
    );
  }
}

class _BackCircleButton extends StatelessWidget {
  const _BackCircleButton({
    required this.widthScale,
    required this.onTap,
  });

  final double widthScale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 34 * widthScale,
        height: 34 * widthScale,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
            width: 0.8,
          ),
        ),
        child: Icon(
          Icons.chevron_left_rounded,
          color: Colors.white,
          size: 22 * widthScale,
        ),
      ),
    );
  }
}

class _SpaceChip extends StatelessWidget {
  const _SpaceChip({
    required this.label,
    required this.active,
    required this.widthScale,
    required this.onTap,
  });

  final String label;
  final bool active;
  final double widthScale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: 8 * widthScale,
          vertical: 10 * widthScale,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: active
              ? Colors.white.withValues(alpha: 0.16)
              : Colors.white.withValues(alpha: 0.10),
          border: Border.all(
            color: Colors.white.withValues(alpha: active ? 0.92 : 0.22),
            width: active ? 1.4 : 1,
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: const Color(0xFFBDAEFF).withValues(alpha: 0.38),
                    blurRadius: 12,
                    spreadRadius: 0.8,
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11 * widthScale,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

/// Selected segment: `linear-gradient(270.64deg, #9E5DD7 1.85%, #3B3268 99.65%)`.
const _durationToggleSelectedGradient = LinearGradient(
  begin: Alignment(-0.9999, 0.0148),
  end: Alignment(0.9999, -0.0148),
  colors: [
    Color(0xFF0E0139),
    Color(0xFF3B3268),
  ],
  stops: [0.0185, 0.9965],
);

class _DurationToggle extends StatelessWidget {
  const _DurationToggle({
    required this.widthScale,
    required this.heightScale,
    required this.stayAllNight,
    required this.onChanged,
  });

  final double widthScale;
  final double heightScale;
  final bool stayAllNight;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final h = 45 * heightScale;
    return Container(
      height: h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14 * widthScale),
        color: Colors.black.withValues(alpha: 0.28),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14 * widthScale),
        child: Row(
          children: [
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => onChanged(true),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient:
                          stayAllNight ? _durationToggleSelectedGradient : null,
                    ),
                    child: Center(
                      child: Text(
                        'Stay All Night',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5 * widthScale,
                          fontWeight:
                              stayAllNight ? FontWeight.w700 : FontWeight.w500,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Container(
              width: 1,
              height: h * 0.58,
              color: Colors.white.withValues(alpha: 0.22),
            ),
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => onChanged(false),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient:
                          !stayAllNight ? _durationToggleSelectedGradient : null,
                    ),
                    child: Center(
                      child: Text(
                        'Fade after sleep',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13 * widthScale,
                          fontWeight:
                              FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.95),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrimaryActionButton extends StatelessWidget {
  const _PrimaryActionButton({
    required this.widthScale,
    required this.heightScale,
    required this.text,
    required this.onTap,
    this.enabled = true,
  });

  final double widthScale;
  final double heightScale;
  final String text;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final radius = 22 * widthScale;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      behavior: HitTestBehavior.opaque,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: SizedBox(
            width: 325 * widthScale,
            height: 55 * heightScale,
            child: Stack(
              alignment: const Alignment(0, -0.2),
              children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/images/whiteButton.png',
                    fit: BoxFit.fill,
                  ),
                ),
                Text(
                  text,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15 * widthScale,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF2B245E),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GlowDivider extends StatelessWidget {
  const _GlowDivider({required this.widthScale});

  final double widthScale;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: EdgeInsets.symmetric(horizontal: 4 * widthScale),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0x004A447C),
            Color(0xFFEADFF5),
            Color(0xFF4C457D33),
          ],
        ),
      ),
    );
  }
}

