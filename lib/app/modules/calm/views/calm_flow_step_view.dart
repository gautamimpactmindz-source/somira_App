import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';

import '../../../shared/animation/tab_breath_phase.dart';
import '../../../shared/services/audio_playback_feedback.dart';
import '../../../shared/theme/app_tab_flow_theme.dart';
import '../../../shared/widgets/breathing_orb_glow_stack.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../../../shared/widgets/calm_flow_pop_scope.dart';
import '../../../shared/widgets/custom_top_app_bar.dart';
import '../../tabs/views/tabs_root_view.dart';
import '../models/calm_flow_step.dart';
import '../services/calm_flow_service.dart';

class CalmFlowStepController extends GetxController
    with GetSingleTickerProviderStateMixin, WidgetsBindingObserver {
  CalmFlowStepController({
    required this.flowId,
    required this.fallbackTitle,
    required this.fallbackContent,
    this.activeTab = AppBottomTab.calm,
  });

  final String flowId;
  final String fallbackTitle;
  final String fallbackContent;
  final AppBottomTab activeTab;

  CalmFlowStep? step;
  bool isPlaying = false;
  bool preparingPlayback = false;
  int remainingSeconds = 0;

  late final AudioPlayer audioPlayer;
  StreamSubscription<PlayerState>? _playerSub;
  late final AnimationController pulseController;
  Timer? countdownTimer;
  bool isLoaded = false;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    audioPlayer = AudioPlayer();
    _playerSub = audioPlayer.playerStateStream.listen((state) {
      if (state.playing && preparingPlayback) {
        preparingPlayback = false;
      }
      if (isPlaying != state.playing) {
        isPlaying = state.playing;
      }
      if (!isClosed) {
        update();
      }
    });
    pulseController = AnimationController(
      vsync: this,
      duration: TabBreathPhase.cycleDuration,
    );
    pulseController.repeat();
    _loadStep();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    countdownTimer?.cancel();
    unawaited(_playerSub?.cancel());
    unawaited(_disposeAudioPlayer());
    pulseController.dispose();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      countdownTimer?.cancel();
      unawaited(_disposeAudioPlayer());
    }
  }

  Future<void> _disposeAudioPlayer() async {
    try {
      await audioPlayer.stop();
    } catch (_) {}
    try {
      await audioPlayer.dispose();
    } catch (_) {}
  }

  Future<void> _loadStep() async {
    try {
      step = await CalmFlowService.instance.fetchFlowStep(flowId);
    } catch (_) {
      step = null;
    }
    update();
  }

  String get title =>
      (step?.title.isNotEmpty == true) ? step!.title : fallbackTitle;

  String get content =>
      (step?.content.isNotEmpty == true) ? step!.content : fallbackContent;

  bool get isBreathingTimer => title.trim().toLowerCase() == 'breathing timer';

  bool get isBreathingStyleFlow {
    final t = title.trim().toLowerCase();
    return t.contains('breathing');
  }

  Future<void> onBeginTap() async {
    if (isClosed) return;
    final s = step;
    if (s == null || s.audioUrl.isEmpty || s.durationSeconds <= 0) return;
    if (isPlaying) {
      preparingPlayback = false;
      isPlaying = false;
      update();
      await audioPlayer.pause();
      countdownTimer?.cancel();
      return;
    }
    try {
      preparingPlayback = true;
      update();
      if (!isLoaded) {
        await audioPlayer.setUrl(s.audioUrl);
        await audioPlayer.setLoopMode(LoopMode.one);
        try {
          await audioPlayer.setSkipSilenceEnabled(true);
        } catch (_) {}
        isLoaded = true;
        if (remainingSeconds <= 0) {
          remainingSeconds = s.durationSeconds;
        }
      }
      preparingPlayback = true;
      update();
      unawaited(audioPlayer.play());
      if (isClosed) return;
      countdownTimer?.cancel();
      countdownTimer = Timer.periodic(const Duration(seconds: 1), (
        timer,
      ) async {
        if (isClosed) {
          timer.cancel();
          return;
        }
        if (!isPlaying) return;
        if (remainingSeconds <= 1) {
          timer.cancel();
          await audioPlayer.stop();
          isLoaded = false;
          isPlaying = false;
          remainingSeconds = 0;
          update();
          return;
        }
        remainingSeconds -= 1;
        update();
      });
    } catch (_) {
      isLoaded = false;
      countdownTimer?.cancel();
      preparingPlayback = false;
      isPlaying = false;
      AudioPlaybackFeedback.showLoadingSoundSnackbarUnlessCalmTab(activeTab);
      update();
    }
  }

  Future<void> stopForNavigation() async {
    if (isClosed) return;
    countdownTimer?.cancel();
    isPlaying = false;
    try {
      await audioPlayer.stop();
    } catch (_) {}
    pulseController
      ..stop()
      ..value = 0;
    if (!isClosed) {
      update();
    }
  }

  Future<void> stopAudioAndPopBack() async {
    if (isClosed) return;
    await stopForNavigation();
    if (!isClosed) {
      Get.back<void>();
    }
  }
}

class CalmFlowStepView extends StatelessWidget {
  const CalmFlowStepView({
    super.key,
    required this.flowId,
    required this.fallbackTitle,
    required this.fallbackContent,
    this.backgroundAsset,
    this.activeTab = AppBottomTab.calm,
    this.hideSubtitle = false,
    this.suppressBreathingOrb = false,
  });

  final String flowId;
  final String fallbackTitle;
  final String fallbackContent;
  final String? backgroundAsset;
  final AppBottomTab activeTab;
  final bool hideSubtitle;
  final bool suppressBreathingOrb;

  @override
  Widget build(BuildContext context) {
    final screenBg = backgroundAsset ?? activeTab.flowScreenBackgroundAsset;
    final contentColor = activeTab.flowPrimaryTextColor;

    return GetBuilder<CalmFlowStepController>(
      init: CalmFlowStepController(
        flowId: flowId,
        fallbackTitle: fallbackTitle,
        fallbackContent: fallbackContent,
        activeTab: activeTab,
      ),
      global: false,
      builder: (controller) => CalmFlowPopScope(
        onExit: controller.stopAudioAndPopBack,
        child: Scaffold(
          body: AppBackground.custom(
            backgroundAsset: screenBg,
            child: SafeArea(
              top: false,
              left: false,
              right: false,
              bottom: false,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final widthScale = constraints.maxWidth / 375.0;
                  final heightScale = constraints.maxHeight / 812.0;
                  final calmOrbW =
                      260 * widthScale * TabBreathPhase.layoutSizeBoost;
                  final calmOrbH =
                      280 * heightScale * TabBreathPhase.layoutSizeBoost;
                  final calmOrbGlowD = calmOrbW < calmOrbH
                      ? calmOrbW
                      : calmOrbH;
                  final showBreathingOrb = !suppressBreathingOrb &&
                      (controller.isBreathingTimer ||
                          (controller.isBreathingStyleFlow &&
                              controller.isPlaying));
                  final showIntroCopy =
                      !controller.isBreathingTimer || suppressBreathingOrb;
                  return Stack(
                    children: [
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: CustomTopAppBar(
                          title: controller.title,
                          onBackPressed: () {
                            unawaited(
                              CalmFlowPopScope.runExit(
                                controller.stopAudioAndPopBack,
                              ),
                            );
                          },
                          titleColor: Colors.white,
                          titleShadows: const [
                            Shadow(
                              offset: Offset(0, 1),
                              blurRadius: 4,
                              color: Color(0x63000000),
                            ),
                          ],
                          backIconColor: activeTab.flowAppBarBackIconColor,
                        ),
                      ),
                      Positioned(
                        top: 179 * heightScale,
                        left: 0,
                        right: 0,
                        child: !showIntroCopy
                            ? const SizedBox.shrink()
                            : AnimatedSlide(
                                duration: const Duration(milliseconds: 600),
                                curve: Curves.easeInOut,
                                offset: controller.isPlaying
                                    ? const Offset(0, -0.2)
                                    : Offset.zero,
                                child: AnimatedOpacity(
                                  duration: const Duration(milliseconds: 600),
                                  curve: Curves.easeInOut,
                                  opacity: controller.isPlaying ? 0.0 : 1.0,
                                  child: Column(
                                    children: [
                                      Text(
                                        controller.title,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 28 * widthScale,
                                          fontWeight: FontWeight.w600,
                                          color: contentColor,
                                        ),
                                      ),
                                      if (!hideSubtitle &&
                                          controller.content.trim().isNotEmpty) ...[
                                        SizedBox(height: 8 * heightScale),
                                        Text(
                                          controller.content,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 18 * widthScale,
                                            fontWeight: FontWeight.w400,
                                            color: contentColor,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                      ),
                      Positioned(
                        top: showBreathingOrb
                            ? 200 * heightScale
                            : 286 * heightScale,
                        left: showBreathingOrb
                            ? (constraints.maxWidth - calmOrbW) / 2 -
                                  (0.27 * widthScale)
                            : (constraints.maxWidth - (261 * widthScale)) / 2 -
                                  (2 * widthScale),
                        child: SizedBox(
                          width: showBreathingOrb
                              ? calmOrbW
                              : 261 * widthScale,
                          height: showBreathingOrb
                              ? calmOrbH
                              : 146 * heightScale,
                          child: showBreathingOrb
                              ? BreathingOrbAnimatedGlow(
                                  animation: controller.pulseController,
                                  diameter: calmOrbGlowD,
                                  glowColor: const Color(0xFFC4B8F5),
                                  child: Image.asset(
                                    'assets/images/sphereCalm.png',
                                    fit: BoxFit.contain,
                                  ),
                                )
                              : Image.asset(
                                  'assets/images/sound_wave_animation.gif',
                                  fit: BoxFit.contain,
                                ),
                        ),
                      ),
                      Positioned(
                        top: 598 * heightScale,
                        left:
                            (constraints.maxWidth - (220 * widthScale)) / 2 -
                            (0.5 * widthScale),
                        child: GestureDetector(
                          onTap: controller.step == null
                              ? null
                              : controller.onBeginTap,
                          behavior: HitTestBehavior.opaque,
                          child: SizedBox(
                            width: 220 * widthScale,
                            height: 50 * heightScale,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(22),
                                gradient: const LinearGradient(
                                  begin: Alignment(0, 1),
                                  end: Alignment(0, -1),
                                  colors: [
                                    Color(0xFFE3D8F2),
                                    Color(0xFFF4EBFA),
                                  ],
                                  stops: [0.036, 1.034],
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0xA665849E),
                                    offset: Offset(0, 4),
                                    blurRadius: 9,
                                  ),
                                ],
                              ),
                              child: Center(
                                child: controller.preparingPlayback
                                    ? SizedBox(
                                        width: 20 * widthScale,
                                        height: 20 * widthScale,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: contentColor,
                                        ),
                                      )
                                    : Text(
                                        controller.isPlaying
                                            ? 'Pause'
                                            : 'Begin',
                                        style: TextStyle(
                                          fontSize: 15 * widthScale,
                                          fontWeight: FontWeight.w600,
                                          color: contentColor,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0 * widthScale,
                        right: 0 * widthScale,
                        bottom: 0 * heightScale,
                        child: AppBottomNavBar(
                          activeTab: activeTab,
                          onTabSelected: (tab) async {
                            await controller.stopForNavigation();
                            Get.off(() => TabsRootView(initialTab: tab));
                          },
                          widthScale: widthScale,
                          heightScale: heightScale,
                          backgroundAsset: activeTab.flowDetailNavBarAsset,
                          backgroundColor: null,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
