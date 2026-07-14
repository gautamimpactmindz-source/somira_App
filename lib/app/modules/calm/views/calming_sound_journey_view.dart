import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart' show LoopMode, ProcessingState;
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import '../../../shared/services/app_audio_playback_service.dart';
import '../../../shared/services/audio_playback_feedback.dart';
import '../../../shared/services/freemium_paywall_service.dart';
import '../../../shared/theme/app_tab_flow_theme.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../../../shared/widgets/calm_flow_pop_scope.dart';
import '../../../shared/widgets/custom_top_app_bar.dart';
import '../../../shared/widgets/discrete_minutes_slider.dart';
import '../../tabs/views/tabs_root_view.dart';
import '../models/calm_flow_journey.dart';
import '../services/calm_flow_service.dart';

class _JourneyVisual {
  const _JourneyVisual({
    required this.imageAsset,
    required this.videoUrl,
  });

  final String imageAsset;
  final String videoUrl;
}

/// Step index pairs card art with its background video — keep in sync.
const _journeyVisuals = [
  _JourneyVisual(
    imageAsset: 'assets/images/gentleRain.png',
    videoUrl:
        'https://meditationmedia.s3.eu-north-1.amazonaws.com/videos/rain_video_comppere.mp4',
  ),
  _JourneyVisual(
    imageAsset: 'assets/images/oceanDrift.png',
    videoUrl:
        'https://meditationmedia.s3.eu-north-1.amazonaws.com/videos/ocean_compressed.mp4',
  ),
  _JourneyVisual(
    imageAsset: 'assets/images/eveBreeze.png',
    videoUrl:
        'https://meditationmedia.s3.eu-north-1.amazonaws.com/videos/wind_compressed.mp4',
  ),
];

const _journeyPresetMinutes = [20, 30, 60];
const _journeyCardDesignWidth = 329.0;
const _journeyCardDesignHeight = 79.0;

/// Fade chrome (description, cards, duration, slider) in/out with the video layer.
const _journeyChromeFadeDuration = Duration(milliseconds: 550);

String _journeyVideoUrlForVisualIndex(int visualIndex) {
  return _journeyVisuals[visualIndex % _journeyVisuals.length].videoUrl;
}

class CalmingSoundJourneyController extends GetxController {
  CalmingSoundJourneyController({
    required this.flowId,
    this.activeTab = AppBottomTab.calm,
  });

  final String flowId;
  final AppBottomTab activeTab;

  CalmFlowJourney? journey;
  String? loadError;
  bool isLoading = true;

  int selectedStepIndex = 0;
  bool hasUserSelectedSound = false;
  int selectedMinutes = 30;
  double sliderMinutes = 30.0;

  bool isPlaying = false;
  bool isPreparingPlayback = false;
  int? playingStepIndex;

  bool get isImmersivePlaying => isPlaying && playingStepIndex != null;

  bool get isSessionActive => isPreparingPlayback || isImmersivePlaying;

  late final AppAudioPlaybackService _playback;
  var _playbackCancelled = false;
  Timer? _sessionTimer;

  @override
  void onInit() {
    super.onInit();
    _playback = AppAudioPlaybackService();
    // Pre-initialize all background videos once so swaps are smooth.
    unawaited(JourneyVideoPreloadCache.instance.preloadAll());
    unawaited(_loadJourney());
  }

  Future<void> _loadJourney() async {
    isLoading = true;
    loadError = null;
    update();
    try {
      journey = await CalmFlowService.instance.fetchCalmFlowJourney(flowId);
      loadError = null;
      if (journey != null &&
          journey!.steps.isNotEmpty &&
          selectedStepIndex >= journey!.steps.length) {
        selectedStepIndex = 0;
      }
    } catch (e) {
      journey = null;
      loadError = e.toString();
    } finally {
      isLoading = false;
      if (!isClosed) {
        update();
      }
    }
  }

  void selectStep(int index) {
    if (isSessionActive) return;
    final j = journey;
    if (j == null || index < 0 || index >= j.steps.length) return;
    selectedStepIndex = index;
    hasUserSelectedSound = true;
    update();
  }

  void selectPreset(int minutes) {
    selectedMinutes = minutes;
    sliderMinutes = minutes.toDouble();
    update();
  }

  void updateSlider(double value) {
    sliderMinutes = value;
    selectedMinutes = value.round();
    update();
  }

  int get _targetSessionSeconds => (selectedMinutes * 60).clamp(60, 24 * 3600);

  Future<void> stopJourney() async {
    if (isClosed) return;
    _playbackCancelled = true;
    _sessionTimer?.cancel();
    _sessionTimer = null;
    try {
      await _playback.stop();
    } catch (_) {}
    await JourneyVideoPreloadCache.instance.pauseAll();
    isPreparingPlayback = false;
    isPlaying = false;
    playingStepIndex = null;
    update();
  }

  Future<void> _configureJourneyAudioSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(
        const AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.playback,
          avAudioSessionCategoryOptions:
              AVAudioSessionCategoryOptions.mixWithOthers,
          androidAudioAttributes: AndroidAudioAttributes(
            contentType: AndroidAudioContentType.music,
            usage: AndroidAudioUsage.media,
          ),
          androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
        ),
      );
      await session.setActive(true);
    } catch (_) {}
  }

  Future<void> _keepJourneyVideoPlaying(int visualIndex) async {
    try {
      await JourneyVideoPreloadCache.instance.activate(
        _journeyVideoUrlForVisualIndex(visualIndex),
      );
    } catch (_) {}
  }

  Future<void> onSoundCardTap(int index) async {
    final j = journey;
    if (j == null || j.steps.isEmpty) return;
    if (index < 0 || index >= j.steps.length) return;

    if (isSessionActive) {
      await stopJourney();
    }

    selectedStepIndex = index;
    hasUserSelectedSound = true;
    update();
    await beginJourney();
  }

  Future<void> beginJourney() async {
    final j = journey;
    if (j == null || j.steps.isEmpty || isSessionActive || isClosed) return;

    final step = j.steps[selectedStepIndex];
    final url = step.audioUrl.trim();
    if (url.isEmpty) return;

    try {
      await _playback.stop();
    } catch (_) {}
    _sessionTimer?.cancel();
    _playbackCancelled = false;
    isPreparingPlayback = true;
    isPlaying = false;
    playingStepIndex = selectedStepIndex;
    update();

    final target = _targetSessionSeconds;
    final videoUrl = _journeyVideoUrlForVisualIndex(selectedStepIndex);

    try {
      await _configureJourneyAudioSession();
      await Future.wait([
        _playback.prepareUrl(url, loopMode: LoopMode.one),
        JourneyVideoPreloadCache.instance.prepare(videoUrl),
      ]);
      if (_playbackCancelled || isClosed) return;

      isPreparingPlayback = false;
      isPlaying = true;
      update();

      await Future.wait([
        _playback.startPrepared(),
        JourneyVideoPreloadCache.instance.start(videoUrl),
      ]);
      unawaited(_keepJourneyVideoPlayingWhileAudioPlays(selectedStepIndex));
      await _waitForSessionDuration(target, url);
    } catch (_) {
      if (!isClosed && !_playbackCancelled) {
        AudioPlaybackFeedback.showLoadingSoundSnackbarUnlessCalmTab(activeTab);
      }
    } finally {
      _sessionTimer?.cancel();
      _sessionTimer = null;
      try {
        await _playback.stop();
      } catch (_) {}
      await JourneyVideoPreloadCache.instance.pauseAll();
      if (!isClosed) {
        isPreparingPlayback = false;
        isPlaying = false;
        playingStepIndex = null;
        update();
      }
    }
  }

  Future<void> _waitForSessionDuration(int seconds, String audioUrl) async {
    if (seconds <= 0 || _playbackCancelled || isClosed) return;

    final completer = Completer<void>();
    _sessionTimer = Timer(Duration(seconds: seconds), () {
      if (!completer.isCompleted) completer.complete();
    });

    while (!isClosed && !_playbackCancelled && !completer.isCompleted) {
      final state = _playback.playerState;
      if (!_playback.isPlaying &&
          state.processingState == ProcessingState.completed) {
        try {
          await _playback.playUrl(audioUrl, loopMode: LoopMode.one);
        } catch (_) {}
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
  }

  /// iOS/Android can pause muted video when journey audio claims the session.
  Future<void> _keepJourneyVideoPlayingWhileAudioPlays(int visualIndex) async {
    final deadline = DateTime.now().add(const Duration(seconds: 12));
    while (DateTime.now().isBefore(deadline) &&
        !_playbackCancelled &&
        !isClosed &&
        _playback.isPlaying) {
      await _keepJourneyVideoPlaying(visualIndex);
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
  }

  @override
  void onClose() {
    _playbackCancelled = true;
    _sessionTimer?.cancel();
    unawaited(_disposePlayer());
    super.onClose();
  }

  Future<void> _disposePlayer() async {
    await _playback.dispose();
  }
}

class CalmingSoundJourneyView extends StatelessWidget {
  const CalmingSoundJourneyView({
    super.key,
    required this.flowId,
    this.activeTab = AppBottomTab.calm,
  });

  final String flowId;
  final AppBottomTab activeTab;

  Future<void> _stopAndBack(CalmingSoundJourneyController controller) async {
    await controller.stopJourney();
    Get.back<void>();
  }

  Future<void> _leaveToTab(
    CalmingSoundJourneyController controller,
    AppBottomTab tab,
  ) async {
    await controller.stopJourney();
    Get.off(() => TabsRootView(initialTab: tab));
  }

  String _cardTitle(CalmJourneyStep step, int index) {
    final c = step.content.trim();
    if (c.isNotEmpty) return c;
    return 'Ambient ${c}';
  }

  @override
  Widget build(BuildContext context) {
    final tab = activeTab;
    final screenBg = tab.flowScreenBackgroundAsset;
    final contentColor = tab.flowPrimaryTextColor;
    final sliderAccent = tab.flowSliderAccent;

    return GetBuilder<CalmingSoundJourneyController>(
      init: CalmingSoundJourneyController(flowId: flowId, activeTab: tab),
      global: false,
      builder: (controller) {
        final journey = controller.journey;
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            unawaited(() async {
              if (controller.isSessionActive) {
                await controller.stopJourney();
                return;
              }
              await _stopAndBack(controller);
              FreemiumPaywallService.maybeShowExitSessionPaywall();
            }());
          },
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
                  final isImmersivePlaying = controller.isImmersivePlaying;
                  final isPreparingPlayback = controller.isPreparingPlayback;
                  final isSessionActive = controller.isSessionActive;
                  final journeyVideoVisible =
                      !controller.isLoading && isImmersivePlaying;
                  final foregroundColor =
                      isImmersivePlaying ? Colors.white : contentColor;

                  return Stack(
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 700),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            child: journeyVideoVisible
                                ? _JourneyPlayingVisual(
                                    key: ValueKey<int>(
                                      controller.playingStepIndex!,
                                    ),
                                    visualIndex: controller.playingStepIndex!,
                                  )
                                : const SizedBox.shrink(
                                    key: ValueKey<String>('no-video'),
                                  ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: IgnorePointer(
                          ignoring: isImmersivePlaying,
                          child: AnimatedOpacity(
                            duration: _journeyChromeFadeDuration,
                            curve: Curves.easeInOutCubic,
                            opacity: isImmersivePlaying ? 0.0 : 1.0,
                            child: CustomTopAppBar(
                              title: journey?.title.isNotEmpty == true
                                  ? journey!.title
                                  : 'Calming Sound Journey',
                              onBackPressed: () {
                                unawaited(() async {
                                  if (controller.isSessionActive) {
                                    await controller.stopJourney();
                                    return;
                                  }
                                  await CalmFlowPopScope.runExit(
                                    () => _stopAndBack(controller),
                                  );
                                }());
                              },
                              titleColor: Colors.white,
                              titleShadows: const [
                                Shadow(
                                  offset: Offset(0, 1),
                                  blurRadius: 4,
                                  color: Color(0x63000000),
                                ),
                              ],
                              backIconColor: contentColor,
                            ),
                          ),
                        ),
                      ),
                      if (isImmersivePlaying)
                        Positioned(
                          top: 56 * heightScale,
                          left: 24 * widthScale,
                          child: _JourneyExitButton(
                            widthScale: widthScale,
                            onTap: () {
                              unawaited(controller.stopJourney());
                            },
                          ),
                        ),
                      Positioned(
                        top: 134 * heightScale,
                        left: 0,
                        right: 0,
                        child: IgnorePointer(
                          ignoring: isSessionActive,
                          child: AnimatedOpacity(
                            duration: _journeyChromeFadeDuration,
                            curve: Curves.easeInOutCubic,
                            opacity: isSessionActive ? 0.0 : 1.0,
                            child: Text(
                              // journey?.description.isNotEmpty == true
                              //     ? journey!.description
                              //     : 
                                  'Choose a space to relax unwind',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14 * widthScale,
                                fontWeight: FontWeight.w500,
                                color: foregroundColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 170 * heightScale,
                        left: 24 * widthScale,
                        right: 24 * widthScale,
                        bottom: 320 * heightScale,
                        child: IgnorePointer(
                          ignoring: isSessionActive,
                          child: AnimatedOpacity(
                            duration: _journeyChromeFadeDuration,
                            curve: Curves.easeInOutCubic,
                            opacity: isSessionActive ? 0.0 : 1.0,
                            child: _JourneyBody(
                              controller: controller,
                              widthScale: widthScale,
                              heightScale: heightScale,
                              cardTitle: _cardTitle,
                              contentColor: foregroundColor,
                              cardAccent: sliderAccent,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 450 * heightScale,
                        left: 24 * widthScale,
                        right: 24 * widthScale,
                        child: IgnorePointer(
                          ignoring: isSessionActive,
                          child: AnimatedOpacity(
                            duration: _journeyChromeFadeDuration,
                            curve: Curves.easeInOutCubic,
                            opacity: isSessionActive ? 0.0 : 1.0,
                            child: _JourneyDurationSelector(
                              widthScale: widthScale,
                              selectedMinutes: controller.selectedMinutes,
                              labelColor: foregroundColor,
                              onSelect: controller.selectPreset,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 510 * heightScale,
                        left: 24 * widthScale,
                        right: 24 * widthScale,
                        child: IgnorePointer(
                          ignoring: isSessionActive,
                          child: AnimatedOpacity(
                            duration: _journeyChromeFadeDuration,
                            curve: Curves.easeInOutCubic,
                            opacity: isSessionActive ? 0.0 : 1.0,
                            child: DiscreteMinutesSlider(
                              presetMinutes: _journeyPresetMinutes,
                              valueMinutes: controller.sliderMinutes,
                              enabled: !isSessionActive,
                              sliderAccent: isImmersivePlaying
                                  ? Colors.white
                                  : sliderAccent,
                              onChanged: controller.updateSlider,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0 * widthScale,
                        right: 0 * widthScale,
                        bottom: 0 * heightScale,
                        child: IgnorePointer(
                          ignoring: isSessionActive,
                          child: AnimatedOpacity(
                            duration: _journeyChromeFadeDuration,
                            curve: Curves.easeInOutCubic,
                            opacity: isSessionActive ? 0.0 : 1.0,
                            child: AppBottomNavBar(
                              activeTab: tab,
                              onTabSelected: (t) {
                                unawaited(_leaveToTab(controller, t));
                              },
                              widthScale: widthScale,
                              heightScale: heightScale,
                              backgroundAsset: tab.flowDetailNavBarAsset,
                              backgroundColor: null,
                            ),
                          ),
                        ),
                      ),
                      if (isPreparingPlayback)
                        Positioned.fill(
                          child: ColoredBox(
                            color: Colors.black.withValues(alpha: 0.42),
                            child: Center(
                              child: SizedBox(
                                width: 36 * widthScale,
                                height: 36 * widthScale,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
          ),
        );
      },
    );
  }
}

class _JourneyExitButton extends StatelessWidget {
  const _JourneyExitButton({
    required this.widthScale,
    required this.onTap,
  });

  final double widthScale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.2),
      shape: StadiumBorder(
        side: BorderSide(
          color: Colors.white.withValues(alpha: 0.45),
          width: 0.8,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 14 * widthScale,
            vertical: 8 * widthScale,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.close_rounded,
                color: Colors.white,
                size: 18 * widthScale,
              ),
              SizedBox(width: 6 * widthScale),
              Text(
                'Exit',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14 * widthScale,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  shadows: const [
                    Shadow(
                      offset: Offset(0, 1),
                      blurRadius: 4,
                      color: Color(0x63000000),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JourneyBody extends StatelessWidget {
  const _JourneyBody({
    required this.controller,
    required this.widthScale,
    required this.heightScale,
    required this.cardTitle,
    required this.contentColor,
    required this.cardAccent,
  });

  final CalmingSoundJourneyController controller;
  final double widthScale;
  final double heightScale;
  final String Function(CalmJourneyStep step, int index) cardTitle;
  final Color contentColor;
  final Color cardAccent;

  @override
  Widget build(BuildContext context) {
    if (controller.isLoading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (controller.loadError != null) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(16 * widthScale),
          child: Text(
            'Could not load this journey.\n${controller.loadError}',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13 * widthScale, color: contentColor),
          ),
        ),
      );
    }
    final steps = controller.journey?.steps ?? const <CalmJourneyStep>[];
    if (steps.isEmpty) {
      return Center(
        child: Text(
          'No sounds available yet.',
          style: TextStyle(fontSize: 14 * widthScale, color: contentColor),
        ),
      );
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            _JourneySoundCard(
              imageAsset:
                  _journeyVisuals[i % _journeyVisuals.length].imageAsset,
              title: cardTitle(steps[i], i),
              subtitle: steps[i].audioClipSeconds > 0
                  ? '${steps[i].audioClipSeconds}s clip'
                  : null,
              widthScale: widthScale,
              heightScale: heightScale,
              accent: cardAccent,
              selected:
                  controller.hasUserSelectedSound &&
                  controller.selectedStepIndex == i,
              isPlaying: controller.playingStepIndex == i,
              onTap: () => unawaited(controller.onSoundCardTap(i)),
            ),
            if (i != steps.length - 1) SizedBox(height: 14 * heightScale),
          ],
        ],
      ),
    );
  }
}

class _JourneyPlayingVisual extends StatelessWidget {
  const _JourneyPlayingVisual({super.key, required this.visualIndex});

  final int visualIndex;

  @override
  Widget build(BuildContext context) {
    final videoUrl = _journeyVideoUrlForVisualIndex(visualIndex);
    return Stack(
      fit: StackFit.expand,
      children: [
        _LoopNetworkVideoBackground(
          videoUrl: videoUrl,
          rotateLeft: false,
        ),
        Container(color: Colors.black.withValues(alpha: 0.14)),
      ],
    );
  }
}

class _LoopNetworkVideoBackground extends StatefulWidget {
  const _LoopNetworkVideoBackground({
    required this.videoUrl,
    this.rotateLeft = false,
  });

  final String videoUrl;
  final bool rotateLeft;

  @override
  State<_LoopNetworkVideoBackground> createState() =>
      _LoopNetworkVideoBackgroundState();
}

class _LoopNetworkVideoBackgroundState extends State<_LoopNetworkVideoBackground> {
  VideoPlayerController? _videoController;
  Future<void>? _initFuture;

  @override
  void initState() {
    super.initState();
    _initFuture = JourneyVideoPreloadCache.instance
        .controllerFor(widget.videoUrl)
        .then((controller) async {
      _videoController = controller;
      await JourneyVideoPreloadCache.instance.activate(widget.videoUrl);
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant _LoopNetworkVideoBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl == widget.videoUrl) return;
    _initFuture = JourneyVideoPreloadCache.instance
        .controllerFor(widget.videoUrl)
        .then((controller) async {
      _videoController = controller;
      await JourneyVideoPreloadCache.instance.activate(widget.videoUrl);
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    // Do not pause here — AnimatedSwitcher rebuilds would stop video when audio
    // starts. JourneyVideoPreloadCache.pauseAll() runs from stopJourney on exit.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initFuture,
      builder: (context, snapshot) {
        final vc = _videoController;
        if (snapshot.connectionState != ConnectionState.done ||
            vc == null ||
            !vc.value.isInitialized) {
          return Container(color: const Color(0xFF1E3550));
        }
        return FittedBox(
          fit: BoxFit.cover,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(
            width: vc.value.size.width,
            height: vc.value.size.height,
            child: Transform.rotate(
              angle: widget.rotateLeft ? -math.pi / 2 : 0,
              child: VideoPlayer(vc),
            ),
          ),
        );
      },
    );
  }
}

class JourneyVideoPreloadCache {
  JourneyVideoPreloadCache._();
  static final instance = JourneyVideoPreloadCache._();

  final Map<String, VideoPlayerController> _controllers = {};
  final Map<String, Future<void>> _inits = {};
  final Map<String, String> _localPaths = {};
  final Map<String, Future<String?>> _downloadFutures = {};
  Future<void>? _prefetchFuture;

  Future<void> preloadAll() async {
    // Download/cache only. Do not initialize video decoders during prefetch,
    // which can compete with UI rendering and cause stutter.
    _prefetchFuture ??= _prefetchDownloadsOnly();
    await _prefetchFuture;
  }

  Future<void> _prefetchDownloadsOnly() async {
    for (final visual in _journeyVisuals) {
      await _ensureLocalFile(visual.videoUrl);
    }
  }

  Future<VideoPlayerController> controllerFor(String videoUrl) async {
    final existing = _controllers[videoUrl];
    if (existing != null) {
      if (existing.value.isInitialized) return existing;
      final pending = _inits[videoUrl];
      if (pending != null) {
        await pending;
        return existing;
      }
    }

    final localPath = await _ensureLocalFile(videoUrl);
    final videoOptions = VideoPlayerOptions(mixWithOthers: true);
    final controller = existing ??
        (localPath != null
            ? VideoPlayerController.file(
                File(localPath),
                videoPlayerOptions: videoOptions,
              )
            : VideoPlayerController.networkUrl(
                Uri.parse(videoUrl),
                videoPlayerOptions: videoOptions,
              ));
    _controllers[videoUrl] = controller;
    _inits[videoUrl] = () async {
      if (!controller.value.isInitialized) {
        await controller.initialize();
      }
      await controller.setLooping(true);
      await controller.setVolume(0);
      await controller.pause();
    }();

    await _inits[videoUrl];
    return controller;
  }

  Future<void> activate(String videoUrl) async {
    await controllerFor(videoUrl);
    for (final entry in _controllers.entries) {
      try {
        if (entry.key == videoUrl) {
          await entry.value.play();
        } else {
          await entry.value.pause();
        }
      } catch (_) {}
    }
  }

  Future<void> prepare(String videoUrl) async {
    final controller = await controllerFor(videoUrl);
    try {
      if (controller.value.isInitialized) {
        await controller.seekTo(Duration.zero);
        await controller.pause();
      }
    } catch (_) {}
  }

  Future<void> start(String videoUrl) async {
    await activate(videoUrl);
  }

  Future<void> pause(String videoUrl) async {
    final c = _controllers[videoUrl];
    if (c == null) return;
    try {
      await c.pause();
    } catch (_) {}
  }

  Future<void> pauseAll() async {
    for (final c in _controllers.values) {
      try {
        if (c.value.isInitialized && c.value.isPlaying) {
          await c.pause();
        }
      } catch (_) {}
    }
  }

  Future<String?> _ensureLocalFile(String videoUrl) async {
    final cachedPath = _localPaths[videoUrl];
    if (cachedPath != null && await File(cachedPath).exists()) {
      return cachedPath;
    }
    final existingFuture = _downloadFutures[videoUrl];
    if (existingFuture != null) {
      final path = await existingFuture;
      if (path != null) _localPaths[videoUrl] = path;
      return path;
    }

    final future = _downloadVideoToLocal(videoUrl);
    _downloadFutures[videoUrl] = future;
    final path = await future;
    if (path != null) _localPaths[videoUrl] = path;
    return path;
  }

  Future<String?> _downloadVideoToLocal(String videoUrl) async {
    try {
      final uri = Uri.parse(videoUrl);
      final baseDir = await getApplicationSupportDirectory();
      final cacheDir = Directory('${baseDir.path}/journey_video_cache');
      if (!await cacheDir.exists()) {
        await cacheDir.create(recursive: true);
      }
      final fileName = uri.pathSegments.isNotEmpty
          ? uri.pathSegments.last
          : 'video_${videoUrl.hashCode}.mp4';
      final file = File('${cacheDir.path}/$fileName');
      if (await file.exists() && await file.length() > 0) {
        return file.path;
      }

      final client = HttpClient();
      try {
        final request = await client.getUrl(uri);
        final response = await request.close();
        if (response.statusCode < 200 || response.statusCode >= 300) {
          return null;
        }
        final sink = file.openWrite();
        await response.pipe(sink);
        await sink.close();
        return file.path;
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return null;
    }
  }
}

// class _WindTreesVisual extends StatefulWidget {
//   const _WindTreesVisual();

//   @override
//   State<_WindTreesVisual> createState() => _WindTreesVisualState();
// }

// class _WindTreesVisualState extends State<_WindTreesVisual>
//     with SingleTickerProviderStateMixin {
//   late final AnimationController _controller;

//   @override
//   void initState() {
//     super.initState();
//     _controller = AnimationController(
//       vsync: this,
//       duration: const Duration(seconds: 7),
//     )..repeat();
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return AnimatedBuilder(
//       animation: _controller,
//       builder: (context, _) {
//         return CustomPaint(
//           painter: _WindTreesPainter(progress: _controller.value),
//           size: Size.infinite,
//         );
//       },
//     );
//   }
// }

// class _WindTreesPainter extends CustomPainter {
//   _WindTreesPainter({required this.progress});

//   final double progress;

//   @override
//   void paint(Canvas canvas, Size size) {
//     final bg = Paint()
//       ..shader = const LinearGradient(
//         begin: Alignment.topCenter,
//         end: Alignment.bottomCenter,
//         colors: [Color(0x334CAF50), Color(0x553A7A3E), Color(0x88324E35)],
//       ).createShader(Offset.zero & size);
//     canvas.drawRect(Offset.zero & size, bg);

//     final sway = math.sin(progress * 2 * math.pi) * 10.0;
//     final trunkPaint = Paint()
//       ..color = const Color(0x664E342E)
//       ..strokeCap = StrokeCap.round
//       ..strokeWidth = 4;

//     // Foreground tree trunks.
//     for (final xFactor in [0.18, 0.36, 0.64, 0.84]) {
//       final x = size.width * xFactor;
//       canvas.drawLine(
//         Offset(x, size.height * 1.02),
//         Offset(x + sway * (xFactor - 0.5), size.height * 0.45),
//         trunkPaint,
//       );
//     }

//     // Wind streaks moving left -> right.
//     final windPaint = Paint()
//       ..color = const Color(0x55E8F5E9)
//       ..strokeWidth = 1.6
//       ..strokeCap = StrokeCap.round;
//     for (var i = 0; i < 26; i++) {
//       final y = size.height * (0.18 + (i % 10) * 0.065);
//       final base = (i * 31.0) % size.width;
//       final x = (base + progress * size.width * 1.4) % (size.width + 80) - 40;
//       final curve = math.sin((progress * 2 * math.pi) + i) * 6.0;
//       canvas.drawLine(
//         Offset(x, y + curve),
//         Offset(x + 26, y + curve - 2.5),
//         windPaint,
//       );
//     }

//     // Soft leaf canopy blobs.
//     final canopy = Paint()..color = const Color(0x554CAF50);
//     for (var i = 0; i < 22; i++) {
//       final xf = (i * 37 % 100) / 100.0;
//       final yf = 0.22 + ((i * 19 % 50) / 100.0);
//       final w = 22.0 + (i % 4) * 8.0;
//       final h = 12.0 + (i % 3) * 6.0;
//       final dx = math.sin(progress * 2 * math.pi + i) * 4.0;
//       canvas.drawOval(
//         Rect.fromCenter(
//           center: Offset(size.width * xf + dx, size.height * yf),
//           width: w,
//           height: h,
//         ),
//         canopy,
//       );
//     }
//   }

//   @override
//   bool shouldRepaint(covariant _WindTreesPainter oldDelegate) {
//     return oldDelegate.progress != progress;
//   }
// }

class _JourneySoundCard extends StatelessWidget {
  const _JourneySoundCard({
    required this.imageAsset,
    required this.title,
    required this.widthScale,
    required this.heightScale,
    required this.accent,
    this.subtitle,
    this.selected = false,
    this.isPlaying = false,
    this.onTap,
  });

  final String imageAsset;
  final String title;
  final String? subtitle;
  final double widthScale;
  final double heightScale;
  final Color accent;
  final bool selected;
  final bool isPlaying;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor =
        isPlaying ? accent : const Color(0xCCFFFFFF);
    final borderWidth = isPlaying ? 2.5 : 1.0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          width: _journeyCardDesignWidth * widthScale,
          height: _journeyCardDesignHeight * heightScale,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: borderWidth),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: Image.asset(imageAsset, fit: BoxFit.cover),
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16 * widthScale,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      if (subtitle != null) ...[
                        SizedBox(height: 4 * heightScale),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            fontSize: 12 * widthScale,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ],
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

class _JourneyDurationSelector extends StatelessWidget {
  const _JourneyDurationSelector({
    required this.widthScale,
    required this.selectedMinutes,
    required this.labelColor,
    required this.onSelect,
  });

  final double widthScale;
  final int selectedMinutes;
  final Color labelColor;
  final void Function(int minutes) onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 49,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24.5),
        color: Colors.white.withValues(alpha: 0.26),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.9),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          for (final minutes in _journeyPresetMinutes)
            Expanded(
              child: _JourneyDurationOption(
                label: '$minutes min',
                active: selectedMinutes == minutes,
                widthScale: widthScale,
                labelColor: labelColor,
                onTap: selectedMinutes != minutes
                    ? () => onSelect(minutes)
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}

class _JourneyDurationOption extends StatelessWidget {
  const _JourneyDurationOption({
    required this.label,
    required this.active,
    required this.widthScale,
    required this.labelColor,
    this.onTap,
  });

  final String label;
  final bool active;
  final double widthScale;
  final Color labelColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24.5),
        child: Container(
          height: 49,
          decoration: active
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(24.5),
                  color: const Color(0xFFD1D4ED),
                )
              : null,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14 * widthScale,
                fontWeight: FontWeight.w700,
                color: labelColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
