import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';

import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../../../shared/widgets/calm_flow_pop_scope.dart';
import '../../../shared/widgets/custom_top_app_bar.dart';
import '../../../app.dart' show AppBottomTab;
import '../../tabs/views/tabs_root_view.dart';
import '../models/calm_flow_step.dart';
import '../services/calm_flow_service.dart';

class GroundingExerciseView extends StatelessWidget {
  const GroundingExerciseView({super.key, this.flowId});

  final String? flowId;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<_GroundingExerciseController>(
      init: _GroundingExerciseController(flowId: flowId),
      global: false,
      builder: (controller) => CalmFlowPopScope(
        onExit: controller.stopAndClose,
        child: Scaffold(
        body: AppBackground.custom(
          backgroundAsset: 'assets/images/calmBck.png',
          child: SafeArea(
            top: false,
            left: false,
            right: false,
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final widthScale = constraints.maxWidth / 375.0;
                final heightScale = constraints.maxHeight / 812.0;

                return Stack(
                  children: [
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: CustomTopAppBar(
                        title: 'Grounding Exercise',
                        onBackPressed: () => unawaited(
                          CalmFlowPopScope.runExit(controller.stopAndClose),
                        ),
                        titleColor: Colors.white,
                        titleShadows: const [
                          Shadow(
                            offset: Offset(0, 1),
                            blurRadius: 4,
                            color: Color(0x63000000),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
  top: 179 * heightScale,
  left: 0,
  right: 0,
  child: AnimatedSlide(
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
            'Grounding Exercise',
            style: TextStyle(
              fontSize: 28 * widthScale,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF5C64A6),
            ),
          ),
          SizedBox(height: 8 * heightScale),
          Text(
            'Stay Present and Centered',
            style: TextStyle(
              fontSize: 18 * widthScale,
              fontWeight: FontWeight.w400,
              color: const Color(0xFF5C64A6),
            ),
          ),
        ],
      ),
    ),
  ),
),
                    Positioned(
                      top: 300 * heightScale,
                      left: (constraints.maxWidth - (261 * widthScale)) / 2,
                      child: SizedBox(
                        width: 261 * widthScale,
                        height: 146 * heightScale,
                        child: Image.asset(
                          'assets/images/sound_wave_animation.gif',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 590 * heightScale,
                      left:
                          (constraints.maxWidth - (220 * widthScale)) / 2 -
                          (0.5 * widthScale),
                      child: GestureDetector(
                        onTap: () => unawaited(controller.onBeginTap()),
                        behavior: HitTestBehavior.opaque,
                        child: SizedBox(
                          width: 220 * widthScale,
                          height: 45 * heightScale,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              gradient: const LinearGradient(
                                begin: Alignment(0, 1),
                                end: Alignment(0, -1),
                                colors: [Color(0xFFE3D8F2), Color(0xFFF4EBFA)],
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
                              child: controller.loading
                                  ? SizedBox(
                                      width: 20 * widthScale,
                                      height: 20 * widthScale,
                                      child: const CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Color(0xFF5C64A6),
                                      ),
                                    )
                                  : Text(
                                      controller.isPlaying ? 'Pause' : 'Begin',
                                      style: TextStyle(
                                        fontSize: 15 * widthScale,
                                        fontWeight: FontWeight.w400,
                                        color: const Color(0xFF5C64A6),
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (controller.error != null)
                      Positioned(
                        top: 654 * heightScale,
                        left: 0,
                        right: 0,
                        child: Text(
                          controller.error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11 * widthScale,
                            fontWeight: FontWeight.w500,
                            color: const Color(
                              0xFF5C64A6,
                            ).withValues(alpha: 0.9),
                          ),
                        ),
                      ),
                    Positioned(
                      left: 0 * widthScale,
                      right: 0 * widthScale,
                      bottom: 0 * heightScale,
                      child: AppBottomNavBar(
                        activeTab: AppBottomTab.calm,
                        onTabSelected: (tab) async {
                          await controller.stopForTabSwitch();
                          switch (tab) {
                            case AppBottomTab.discover:
                              Get.off(
                                () => const TabsRootView(
                                  initialTab: AppBottomTab.discover,
                                ),
                              );
                              break;
                            case AppBottomTab.calm:
                              Get.off(
                                () => const TabsRootView(
                                  initialTab: AppBottomTab.calm,
                                ),
                              );
                              break;
                            case AppBottomTab.sleep:
                              Get.off(
                                () => const TabsRootView(
                                  initialTab: AppBottomTab.sleep,
                                ),
                              );
                              break;
                            case AppBottomTab.morning:
                              Get.off(
                                () => const TabsRootView(
                                  initialTab: AppBottomTab.morning,
                                ),
                              );
                              break;
                            case AppBottomTab.profile:
                              Get.off(
                                () => const TabsRootView(
                                  initialTab: AppBottomTab.profile,
                                ),
                              );
                              break;
                          }
                        },
                        widthScale: widthScale,
                        heightScale: heightScale,
                        backgroundAsset: 'assets/images/backAppbar.png',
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

class _GroundingExerciseController extends GetxController
    with WidgetsBindingObserver {
  _GroundingExerciseController({this.flowId});

  final String? flowId;

  late final AudioPlayer _audioPlayer;
  StreamSubscription<PlayerState>? _playerSub;

  CalmFlowStep? _step;
  bool _isLoaded = false;
  bool loading = false;
  bool isPlaying = false;
  String? error;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _audioPlayer = AudioPlayer();
    _playerSub = _audioPlayer.playerStateStream.listen((state) {
      final playingNow = state.playing;
      if (playingNow && loading) {
        loading = false;
      }
      if (playingNow != isPlaying) {
        isPlaying = playingNow;
        if (!isClosed) update();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      unawaited(_disposeAudio());
    }
  }

  Future<void> onBeginTap() async {
    if (loading || isClosed) return;
    if (isPlaying) {
      await _audioPlayer.pause();
      isPlaying = false;
      if (!isClosed) update();
      return;
    }

    loading = true;
    error = null;
    update();
    try {
      await _ensureStepLoaded();
      final url = _step?.audioUrl.trim() ?? '';
      if (url.isEmpty) {
        error = 'Audio not available for this session.';
        return;
      }
      if (!_isLoaded) {
        await _audioPlayer.setUrl(url);
        await _audioPlayer.setLoopMode(LoopMode.one);
        try {
          await _audioPlayer.setSkipSilenceEnabled(true);
        } catch (_) {}
        _isLoaded = true;
      }
      await _audioPlayer.play();
      isPlaying = true;
    } catch (_) {
      error = 'Could not load audio. Please try again.';
    } finally {
      loading = false;
      if (!isClosed) update();
    }
  }

  Future<void> _ensureStepLoaded() async {
    if (_step != null) return;
    final id = flowId?.trim() ?? '';
    if (id.isEmpty) return;
    _step = await CalmFlowService.instance.fetchFlowStep(id);
  }

  Future<void> stopForTabSwitch() async {
    await _audioPlayer.stop();
    isPlaying = false;
    if (!isClosed) update();
  }

  Future<void> stopAndClose() async {
    await _audioPlayer.stop();
    isPlaying = false;
    if (!isClosed) update();
    if (Get.key.currentState?.canPop() ?? false) {
      Get.back<void>();
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _playerSub?.cancel();
    unawaited(_disposeAudio());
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
