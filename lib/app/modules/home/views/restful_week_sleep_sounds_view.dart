import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';

import '../../../shared/theme/app_tab_flow_theme.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../../../shared/widgets/custom_top_app_bar.dart';
import '../../../shared/widgets/shimmer_network_image.dart';
import '../../sleep/models/night_audio_item.dart';
import '../../sleep/services/night_audio_service.dart';
import '../../../shared/services/audio_playback_feedback.dart';
import '../../tabs/views/tabs_root_view.dart';

const _nightSoundImageAssets = [
  'assets/images/nightOcean.png',
  'assets/images/nightRain.png',
  'assets/images/forestNight.png',
  'assets/images/breezeNight.png',
  'assets/images/fireNight.png',
  'assets/images/pinkNoiseNight.png',
];

class RestfulWeekSleepSoundsController extends GetxController
    with WidgetsBindingObserver {
  RestfulWeekSleepSoundsController({required this.screenTitle});

  final String screenTitle;

  bool loading = true;
  String? error;
  List<NightAudioItem> sounds = [];
  int selectedIndex = 0;
  bool isPlaying = false;
  bool preparingPlayback = false;
  String? _loadedPlayable;
  int _playRequestId = 0;

  late final AudioPlayer _player;
  StreamSubscription<PlayerState>? _playerStateSub;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _player = AudioPlayer();
    _playerStateSub = _player.playerStateStream.listen((state) {
      if (isClosed) return;
      if (state.playing) {
        preparingPlayback = false;
      }
      isPlaying = state.playing;
      update();
    });
    unawaited(_load());
  }

  Future<void> _load() async {
    loading = true;
    error = null;
    update();
    try {
      sounds = await NightAudioService.instance.fetchNightAudio();
      if (sounds.isEmpty) {
        error = 'No sounds available.';
      } else {
        selectedIndex = selectedIndex.clamp(0, sounds.length - 1);
      }
    } catch (e) {
      sounds = [];
      error = e.toString();
    } finally {
      loading = false;
      if (!isClosed) update();
    }
  }

  Future<void> selectAndPlaySound(int index) async {
    if (index < 0 || index >= sounds.length) return;
    if (selectedIndex == index && _player.playing) {
      await beginOrPause();
      return;
    }
    selectedIndex = index;
    update();
    await _playSelectedSound();
  }

  Future<void> beginOrPause() async {
    if (sounds.isEmpty) return;
    if (_player.playing) {
      await _player.pause();
      return;
    }
    await _playSelectedSound();
  }

  Future<void> _playSelectedSound() async {
    final requestId = ++_playRequestId;
    final item = sounds[selectedIndex];
    final remoteUrl = item.audioUrl.trim();
    if (remoteUrl.isEmpty) return;

    preparingPlayback = true;
    update();

    try {
      await _player.stop();
      if (requestId != _playRequestId || isClosed) return;

      final playable = await NightAudioService.instance.resolvePlayablePathOrUrl(
        id: item.id,
        remoteUrl: remoteUrl,
      );
      if (requestId != _playRequestId || isClosed) return;

      if (_loadedPlayable != playable) {
        if (playable.startsWith('/')) {
          await _player.setFilePath(playable);
        } else {
          await _player.setUrl(playable);
        }
        _loadedPlayable = playable;
      }

      if (requestId != _playRequestId || isClosed) return;
      await _player.setLoopMode(LoopMode.one);
      await _player.play();
    } catch (_) {
      if (requestId == _playRequestId && !isClosed) {
        preparingPlayback = false;
        isPlaying = false;
        _loadedPlayable = null;
        update();
        AudioPlaybackFeedback.showLoadingSoundSnackbar();
      }
    } finally {
      if (requestId == _playRequestId && !isClosed) {
        preparingPlayback = false;
        update();
      }
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _playerStateSub?.cancel();
    unawaited(_disposePlayer());
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      unawaited(_disposePlayer());
    }
  }

  Future<void> _disposePlayer() async {
    try {
      await _player.stop();
    } catch (_) {}
    try {
      await _player.dispose();
    } catch (_) {}
  }
}

class RestfulWeekSleepSoundsView extends StatelessWidget {
  const RestfulWeekSleepSoundsView({
    super.key,
    required this.screenTitle,
    this.activeTab = AppBottomTab.discover,
  });

  final String screenTitle;
  final AppBottomTab activeTab;

  @override
  Widget build(BuildContext context) {
    final tab = activeTab;
    return GetBuilder<RestfulWeekSleepSoundsController>(
      init: RestfulWeekSleepSoundsController(screenTitle: screenTitle),
      builder: (controller) => Scaffold(
        body: AppBackground.custom(
          backgroundAsset: tab.flowScreenBackgroundAsset,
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
                        title: screenTitle,
                        onBackPressed: Get.back,
                        titleColor: tab.flowAppBarTitleColor,
                        backIconColor: tab.flowAppBarBackIconColor,
                      ),
                    ),
                    Positioned(
                      top: 156 * heightScale,
                      left: 24 * widthScale,
                      right: 24 * widthScale,
                      bottom: 180 * heightScale,
                      child: _SleepSoundsBody(
                        controller: controller,
                        widthScale: widthScale,
                        heightScale: heightScale,
                        textColor: tab.flowPrimaryTextColor,
                      ),
                    ),
                    Positioned(
                      bottom: 128 * heightScale,
                      left: (constraints.maxWidth - (220 * widthScale)) / 2,
                      child: _BeginButton(
                        widthScale: widthScale,
                        heightScale: heightScale,
                        labelColor: tab.flowPrimaryTextColor,
                        isPlaying: controller.isPlaying,
                        isPreparing: controller.preparingPlayback,
                        onTap: controller.beginOrPause,
                        enabled:
                            !controller.loading && controller.sounds.isNotEmpty,
                      ),
                    ),
                    Positioned(
                      left: 0 * widthScale,
                      right: 0 * widthScale,
                      bottom: 0 * heightScale,
                      child: AppBottomNavBar(
                        activeTab: tab,
                        onTabSelected: (t) {
                          Get.off(() => TabsRootView(initialTab: t));
                        },
                        widthScale: widthScale,
                        heightScale: heightScale,
                        backgroundAsset: tab.flowDetailNavBarAsset,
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
    );
  }
}

class _SleepSoundsBody extends StatelessWidget {
  const _SleepSoundsBody({
    required this.controller,
    required this.widthScale,
    required this.heightScale,
    required this.textColor,
  });

  final RestfulWeekSleepSoundsController controller;
  final double widthScale;
  final double heightScale;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    if (controller.loading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (controller.error != null) {
      return Center(
        child: Text(
          controller.error!,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14 * widthScale, color: textColor),
        ),
      );
    }
    return GridView.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 18 * heightScale,
        crossAxisSpacing: 12 * widthScale,
        childAspectRatio: 0.68,
      ),
      itemCount: controller.sounds.length,
      itemBuilder: (context, index) {
        final item = controller.sounds[index];
        final selected = controller.selectedIndex == index;
        return GestureDetector(
          onTap: () => unawaited(controller.selectAndPlaySound(index)),
          child: Column(
            children: [
              Container(
                width: 90 * widthScale,
                height: 90 * widthScale,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: const Color(0xFF6B4FD8).withValues(alpha: 0.35),
                            blurRadius: 12,
                          ),
                        ]
                      : null,
                ),
                child: ClipOval(
                  child: item.audioIconUrl.isNotEmpty
                      ? ShimmerNetworkImage(
                          imageUrl: item.audioIconUrl,
                          width: 90 * widthScale,
                          height: 90 * widthScale,
                          fit: BoxFit.cover,
                          tone: AppShimmerTone.dark,
                          errorBuilder: (context, error, stackTrace) => Image.asset(
                            _nightSoundImageAssets[index % _nightSoundImageAssets.length],
                            fit: BoxFit.cover,
                          ),
                        )
                      : Image.asset(
                          _nightSoundImageAssets[index % _nightSoundImageAssets.length],
                          fit: BoxFit.cover,
                        ),
                ),
              ),
              SizedBox(height: 8 * heightScale),
              Text(
                item.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11 * widthScale,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BeginButton extends StatelessWidget {
  const _BeginButton({
    required this.widthScale,
    required this.heightScale,
    required this.labelColor,
    required this.isPlaying,
    required this.isPreparing,
    required this.onTap,
    required this.enabled,
  });

  final double widthScale;
  final double heightScale;
  final Color labelColor;
  final bool isPlaying;
  final bool isPreparing;
  final Future<void> Function() onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.7,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? () => unawaited(onTap()) : null,
          borderRadius: BorderRadius.circular(22 * widthScale),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22 * widthScale),
            child: SizedBox(
              width: 220 * widthScale,
              height: 50 * heightScale,
              child: Stack(
                alignment: const Alignment(0, -0.2),
                children: [
                  Positioned.fill(
                    child: Image.asset('assets/images/whiteButton.png', fit: BoxFit.fill),
                  ),
                  if (isPreparing)
                    SizedBox(
                      width: 20 * widthScale,
                      height: 20 * widthScale,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: labelColor,
                      ),
                    )
                  else
                    Text(
                      isPlaying ? 'Pause' : 'Begin',
                      style: TextStyle(
                        fontSize: 13 * widthScale,
                        fontWeight: FontWeight.w400,
                        color: labelColor,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
