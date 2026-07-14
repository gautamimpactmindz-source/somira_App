import 'dart:async';
import 'dart:ui';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';

import '../../../shared/auth/auth_storage.dart';
import '../../../shared/services/app_audio_shutdown_service.dart';
import '../../../shared/notifications/push_notification_service.dart';
import '../../../shared/services/app_feedback.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../../morning/controllers/morning_controller.dart';
import '../../sleep/controllers/sleep_view_controller.dart';
import '../../sleep/services/night_audio_service.dart';
import '../services/foreground_snooze_scheduler.dart';
import '../services/snooze_alarm_service.dart';
import '../../tabs/views/tabs_root_view.dart';

class AlarmScreenArgs {
  const AlarmScreenArgs({
    required this.backgroundAsset,
    required this.popupTitle,
    this.popupSubtitle = 'Ocean + Breathwork',
    this.alarmAudioUrl,
  });

  final String backgroundAsset;
  final String popupTitle;
  final String popupSubtitle;
  final String? alarmAudioUrl;

  Map<String, dynamic> toMap() {
    return {
      'backgroundAsset': backgroundAsset,
      'popupTitle': popupTitle,
      'popupSubtitle': popupSubtitle,
      'alarmAudioUrl': alarmAudioUrl,
    };
  }

  static AlarmScreenArgs fromArguments(dynamic args) {
    if (args is AlarmScreenArgs) {
      return args;
    }
    if (args is Map) {
      return AlarmScreenArgs(
        backgroundAsset:
            (args['backgroundAsset'] as String?) ??
            'assets/images/morningBck.png',
        popupTitle: (args['popupTitle'] as String?) ?? 'Wake Me Gently',
        popupSubtitle:
            (args['popupSubtitle'] as String?) ?? 'Ocean + Breathwork',
        alarmAudioUrl: (args['alarmAudioUrl'] as String?)?.trim(),
      );
    }

    return const AlarmScreenArgs(
      backgroundAsset: 'assets/images/morningBck.png',
      popupTitle: 'Wake Me Gently',
      popupSubtitle: 'Ocean + Breathwork',
    );
  }
}

class AlarmScreenView extends StatefulWidget {
  const AlarmScreenView({super.key});

  @override
  State<AlarmScreenView> createState() => _AlarmScreenViewState();
}

class _AlarmScreenViewState extends State<AlarmScreenView>
    with WidgetsBindingObserver {
  AudioPlayer? _alarmPlayer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!AuthStorage.instance.isLoggedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Get.back<void>();
      });
      return;
    }
    _alarmPlayer = AppAudioShutdownService.trackPlayer();
    unawaited(_prepareAndStartAlarmAudio());
  }

  Future<void> _prepareAndStartAlarmAudio() async {
    await _stopCompetingAppAudio();
    // Ensure only one alarm source is active to avoid audio-focus ping-pong.
    await PushNotificationService.instance.stopAllAlarmPlayback();
    if (!mounted) return;

    var url = AlarmScreenArgs.fromArguments(Get.arguments).alarmAudioUrl?.trim() ?? '';
    if (url.isEmpty) {
      url = (await _resolveFallbackAlarmUrl())?.trim() ?? '';
    }
    if (url.isEmpty) {
      if (kDebugMode) {
        debugPrint('[AlarmScreen] no alarm audio URL available');
      }
      return;
    }
    await _startAlarmAudio(url);
  }

  Future<void> _stopCompetingAppAudio() async {
    try {
      if (Get.isRegistered<SleepViewController>()) {
        await Get.find<SleepViewController>().stopSleepForNavigation();
      }
    } catch (_) {}
    try {
      if (Get.isRegistered<MorningController>()) {
        await Get.find<MorningController>().stopAllMorningSounds();
      }
    } catch (_) {}
  }

  Future<String?> _resolveFallbackAlarmUrl() async {
    try {
      final items = await NightAudioService.instance.fetchNightAudio();
      if (items.isEmpty) return null;
      return items.first.audioUrl.trim();
    } catch (_) {
      return null;
    }
  }

  Future<void> _configureAlarmAudioSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(
        const AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.playback,
          avAudioSessionCategoryOptions:
              AVAudioSessionCategoryOptions.duckOthers,
          androidAudioAttributes: AndroidAudioAttributes(
            contentType: AndroidAudioContentType.sonification,
            usage: AndroidAudioUsage.alarm,
          ),
          androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
        ),
      );
      await session.setActive(true);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[AlarmScreen] audio session configure failed: $e');
      }
    }
  }

  Future<void> _waitUntilPlayerReady(AudioPlayer player) async {
    if (player.processingState == ProcessingState.ready ||
        player.processingState == ProcessingState.completed) {
      return;
    }
    await player.processingStateStream.firstWhere(
      (state) =>
          state == ProcessingState.ready ||
          state == ProcessingState.completed,
    );
  }

  Future<void> _startAlarmAudio(String url) async {
    final player = _alarmPlayer;
    if (player == null || !mounted) return;
    try {
      await _configureAlarmAudioSession();
      await player.setUrl(url);
      await player.setLoopMode(LoopMode.one);
      await _waitUntilPlayerReady(player);
      if (!mounted) return;
      await player.play();
      if (kDebugMode) {
        debugPrint('[AlarmScreen] alarm audio playing url=$url');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[AlarmScreen] alarm audio failed: $e');
      }
    }
  }

  Future<void> _stopAllAlarmAudio() async {
    try {
      await _alarmPlayer?.stop();
    } catch (_) {}
    await PushNotificationService.instance.stopAllAlarmPlayback();
  }

  Future<void> _onSnooze() async {
    await _stopAllAlarmAudio();
    final token = AuthStorage.instance.accessToken?.trim();
    if (token != null && token.isNotEmpty) {
      try {
        final response = await SnoozeAlarmService.instance.snooze(token: token);
        if (kDebugMode) {
          debugPrint('[AlarmScreen] Snooze API response: $response');
        }
        final alarmArgs =
            AlarmScreenArgs.fromArguments(Get.arguments).toMap();
        await PushNotificationService.instance
            .cacheAlarmScreenArgsForSnooze(alarmArgs);
        if (WidgetsBinding.instance.lifecycleState ==
            AppLifecycleState.resumed) {
          ForegroundSnoozeScheduler.instance.schedule(alarmArgs);
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('[AlarmScreen] Snooze API failed: $e');
        }
        if (mounted) {
          AppFeedback.showMessage(
            title: 'Snooze',
            message: e.toString().replaceFirst('Exception: ', ''),
          );
        }
      }
    }
    if (mounted) {
      Get.back<void>();
    }
  }

  Future<void> _openMorningAndStartSelectedSound() async {
    if (kDebugMode) {
      debugPrint('[AlarmScreen] Begin Flow tapped');
    }
    await _stopAllAlarmAudio();
    if (kDebugMode) {
      debugPrint('[AlarmScreen] Alarm audio stopped, navigating to Morning tab');
    }
    Get.offAll(
      () => const TabsRootView(
        initialTab: AppBottomTab.morning,
        autoStartMorningFlow: true,
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      _alarmPlayer?.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final player = _alarmPlayer;
    if (player != null) {
      AppAudioShutdownService.untrackPlayer(player);
      player.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final args = AlarmScreenArgs.fromArguments(Get.arguments);

    return LayoutBuilder(
      builder: (context, constraints) {
        final widthScale = constraints.maxWidth / 375.0;
        final heightScale = constraints.maxHeight / 812.0;

        return Scaffold(
          body: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(args.backgroundAsset, fit: BoxFit.cover),
              ),
              Center(
                child: Container(
                  width: 325 * widthScale,
                  padding: EdgeInsets.fromLTRB(
                    16 * widthScale,
                    34 * heightScale,
                    16 * widthScale,
                    26 * heightScale,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: const Color(0xFFE9DEFA).withValues(alpha: 0.7),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                      width: 1,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x331E1138),
                        offset: Offset(0, 8),
                        blurRadius: 14,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        args.popupTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 32 / 2 * widthScale,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF4F4698),
                        ),
                      ),
                      SizedBox(height: 14 * heightScale),
                      Text(
                        args.popupSubtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 26 / 2 * widthScale,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF5A4FA8),
                        ),
                      ),
                      SizedBox(height: 24 * heightScale),
                      _ActionRow(
                        widthScale: widthScale,
                        heightScale: heightScale,
                        onSnooze: _onSnooze,
                        onStop: () async {
                          await _stopAllAlarmAudio();
                          Get.back<void>();
                        },
                        onBeginFlow: () async {
                          await _openMorningAndStartSelectedSound();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.widthScale,
    required this.heightScale,
    required this.onSnooze,
    required this.onStop,
    required this.onBeginFlow,
  });

  final double widthScale;
  final double heightScale;
  final Future<void> Function() onSnooze;
  final Future<void> Function() onStop;
  final Future<void> Function() onBeginFlow;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: Container(
          height: 42 * heightScale,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: Colors.white.withValues(alpha: 0.7),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                offset: Offset(0, 4),
                blurRadius: 7,
              ),
            ],
          ),
          child: Row(
            children: [
              _ActionCell(
                label: 'Snooze',
                active: false,
                widthScale: widthScale,
                onTap: () => unawaited(onSnooze()),
              ),
              _ActionCell(
                label: 'Stop',
                active: false,
                widthScale: widthScale,
                onTap: () => unawaited(onStop()),
              ),
              _ActionCell(
                label: 'Begin Flow',
                active: true,
                widthScale: widthScale,
                onTap: () => unawaited(onBeginFlow()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionCell extends StatelessWidget {
  const _ActionCell({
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
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              gradient: active
                  ? const LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [Color(0xFFB389E6), Color(0xFF5D56C6)],
                    )
                  : null,
            ),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11 * widthScale,
                  fontWeight: FontWeight.w500,
                  color: active ? Colors.white : const Color(0xFF4E4695),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
