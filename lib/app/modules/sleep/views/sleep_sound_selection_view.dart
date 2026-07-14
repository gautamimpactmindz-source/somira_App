import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:somira/app/shared/widgets/custom_top_app_bar.dart';

import '../../../shared/controllers/playback_access_controller.dart';
import '../../../shared/layout/system_bottom_inset.dart';
import '../../../shared/services/playback_access_gate.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../../../shared/widgets/playback_lock_badge.dart';
import '../../../shared/widgets/shimmer_network_image.dart';
import '../../tabs/views/tabs_root_view.dart';
import '../controllers/sleep_sound_selection_controller.dart';

class SleepSoundSelectionView extends StatefulWidget {
  const SleepSoundSelectionView({super.key});

  @override
  State<SleepSoundSelectionView> createState() =>
      _SleepSoundSelectionViewState();
}

class _SleepSoundSelectionViewState extends State<SleepSoundSelectionView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!Get.isRegistered<SleepSoundSelectionController>()) return;
      unawaited(Get.find<SleepSoundSelectionController>().prepareForDisplay());
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final screenWidthScale = screenSize.width / 375.0;
    final screenHeightScale = screenSize.height / 812.0;

    return GetBuilder<SleepSoundSelectionController>(
      builder: (controller) => Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          fit: StackFit.expand,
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
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: CustomTopAppBar(
                      title: 'Sleep',
                      onBackPressed: Get.back,
                      titleColor: Colors.white,
                      backIconColor: Colors.white,
                    ),
                  ),
                  Positioned(
                    top: CustomTopAppBar.preferredHeight,
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final w = screenSize.width / 375.0;
                        final h = screenHeightScale;
                        final horizontalPad = 30 * w;
                        final innerW = screenSize.width - 2 * horizontalPad;
                        final bottomNavReserve =
                            appBottomNavBarContentReserve(context);

                        return SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            horizontalPad,
                            0,
                            horizontalPad,
                            bottomNavReserve + 8,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                                  Text(
                                    'Select your sound',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 14 * w,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white.withValues(
                                        alpha: 0.95,
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: 12 * h),
                                  FutureBuilder<List<SoundChoice>>(
                                    future: controller.soundChoicesFuture,
                                    builder: (context, snapshot) {
                                      if (snapshot.connectionState ==
                                              ConnectionState.waiting &&
                                          !snapshot.hasData) {
                                        return const Center(
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        );
                                      }
                                      final choices =
                                          snapshot.data ??
                                          const <SoundChoice>[];
                                      if (choices.isEmpty) {
                                        return Text(
                                          'Sounds unavailable',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 12 * w,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.white.withValues(
                                              alpha: 0.8,
                                            ),
                                          ),
                                        );
                                      }

                                      return GetBuilder<PlaybackAccessController>(
                                        builder: (_) => Obx(
                                          () => _SoundGrid(
                                            choices: choices,
                                            innerWidth: innerW,
                                            widthScale: w,
                                            heightScale: h,
                                            selectedIndex:
                                                controller.selectedIndex.value,
                                            loadingIndex:
                                                controller.previewLoadingIndex,
                                            onSelect: (i) => controller
                                                .onSoundTap(choices, i),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  if (controller.inlineMessage != null) ...[
                                    SizedBox(height: 5 * h),
                                    Text(
                                      controller.inlineMessage!,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 12 * w,
                                        fontWeight: FontWeight.w500,
                                        color: controller.inlineMessageIsError
                                            ? const Color(0xFFFFC5C5)
                                            : Colors.white.withValues(
                                                alpha: 0.92,
                                              ),
                                      ),
                                    ),
                                  ],
                                  SizedBox(height: 20 * h),
                                  _GlowDivider(widthScale: w),
                                  SizedBox(height: 20 * h),
                                  _NightModeToggle(
                                    widthScale: w,
                                    heightScale: h,
                                    stayAllNight: controller.stayAllNight.value,
                                    behaviourChosen:
                                        controller.hasSelectedBehaviour,
                                    onChanged: controller.onBehaviourSelected,
                                  ),
                                  SizedBox(height: 15 * h),
                                  FutureBuilder<List<SoundChoice>>(
                                    future: controller.soundChoicesFuture,
                                    builder: (context, snapshot) {
                                      final choices =
                                          snapshot.data ??
                                          const <SoundChoice>[];
                                      final idx =
                                          controller.selectedIndex.value;
                                      final wakeLabel =
                                          !controller.hasSelectedSound ||
                                                  choices.isEmpty ||
                                                  idx < 0 ||
                                                  idx >= choices.length
                                              ? '—'
                                              : choices[idx].wakeLabel;
                                      return _AlarmCard(
                                        widthScale: w,
                                        heightScale: h,
                                        wakeLabel: wakeLabel,
                                        timeLabel: controller.formattedAlarmTime,
                                        timeSelected:
                                            controller.hasAlarmTimeSelected,
                                        onAlarmTimeTap: () =>
                                            controller.pickAlarmTime(context),
                                      );
                                    },
                                  ),
                                  SizedBox(height: 20 * h),
                                  Center(
                                    child: _SleepDoneButton(
                                      widthScale: w,
                                      heightScale: h,
                                      isLoading: controller.savingNightFlow,
                                      onPressed: controller.submitNightFlow,
                                    ),
                                  ),
                                  SizedBox(height: 12 * h),
                                ],
                          ),
                        );
                      },
                    ),
                  ),
                  // ── Bottom Navigation Bar ──────────────────────────────
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: AppBottomNavBar(
                      activeTab: AppBottomTab.sleep,
                      onTabSelected: (tab) {
                        Get.off(() => TabsRootView(initialTab: tab));
                      },
                      widthScale: screenSize.width / 375.0,
                      heightScale: screenHeightScale,
                      backgroundAsset: 'assets/images/nightTabBck.png',
                      backgroundColor: null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SoundGrid extends StatelessWidget {
  const _SoundGrid({
    required this.choices,
    required this.innerWidth,
    required this.widthScale,
    required this.heightScale,
    required this.selectedIndex,
    required this.loadingIndex,
    required this.onSelect,
  });

  final List<SoundChoice> choices;
  final double innerWidth;
  final double widthScale;
  final double heightScale;
  final int selectedIndex;
  final int? loadingIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    if (choices.isEmpty) {
      return const SizedBox.shrink();
    }
    const tileBase = 74.0; // Figma: Group 10510 — Width: 74px, Height: 95px
    final cellW = tileBase * widthScale;
    final gap = ((innerWidth - (cellW * 3)) / 2).clamp(0.0, double.infinity);

    Widget rowForRange(int rowStart) {
      final rowItems = choices.skip(rowStart).take(3).toList();
      return Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var c = 0; c < rowItems.length; c++) ...[
            if (c > 0) SizedBox(width: gap),
            _SoundCell(
              choice: rowItems[c],
              size: cellW,
              widthScale: widthScale,
              selected: selectedIndex == rowStart + c,
              isLoading: loadingIndex == rowStart + c,
              isLocked: PlaybackAccessGate.isSoundLocked(rowItems[c].label),
              onTap: () => onSelect(rowStart + c),
            ),
          ],
        ],
      );
    }

    final rowCount = (choices.length / 3).ceil();

    return Column(
      children: [
        for (var r = 0; r < rowCount; r++) ...[
          if (r > 0) SizedBox(height: 14 * heightScale),
          Center(child: rowForRange(r * 3)),
        ],
      ],
    );
  }
}

class _SoundCell extends StatelessWidget {
  const _SoundCell({
    required this.choice,
    required this.size,
    required this.widthScale,
    required this.selected,
    required this.isLoading,
    this.isLocked = false,
    required this.onTap,
  });

  final SoundChoice choice;
  final double size;
  final double widthScale;
  final bool selected;
  final bool isLoading;
  final bool isLocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: size,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                // Figma: Border 1px #FFFFFF on selected item
                border: selected
                    ? Border.all(
                        color: Colors.white,
                        width: 1.5,
                      )
                    : null,
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: const Color(0xFFBDAEFF).withValues(alpha: 0.45),
                          blurRadius: 14,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
              child: ClipOval(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (choice.iconUrl.isNotEmpty)
                      ShimmerNetworkImage(
                        imageUrl: choice.iconUrl,
                        width: size,
                        height: size,
                        fit: BoxFit.cover,
                        tone: AppShimmerTone.dark,
                        borderRadius: BorderRadius.circular(size / 2),
                        errorBuilder: (context, error, stackTrace) =>
                            Image.asset(
                              choice.fallbackAsset,
                              width: size,
                              height: size,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  ColoredBox(
                                    color: Colors.white.withValues(
                                      alpha: 0.08,
                                    ),
                                    child: Icon(
                                      Icons.music_note_rounded,
                                      color: Colors.white54,
                                      size: size * 0.8,
                                    ),
                                  ),
                            ),
                      )
                    else
                      Image.asset(
                        choice.fallbackAsset,
                        width: size,
                        height: size,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            ColoredBox(
                              color: Colors.white.withValues(alpha: 0.08),
                              child: Icon(
                                Icons.music_note_rounded,
                                color: Colors.white54,
                                size: size * 0.8,
                              ),
                            ),
                      ),
                    if (isLoading)
                      Center(
                        child: SizedBox(
                          width: 18 * widthScale,
                          height: 18 * widthScale,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    PlaybackLockBadge(
                      visible: isLocked,
                      size: 12 * widthScale,
                      padding: EdgeInsets.all(3 * widthScale),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 5 * widthScale),
            // Label: fontSize 10 × lineHeight 1.3 × 2 lines ≈ 26px min
            SizedBox(
              height: 28 * widthScale,
              child: Text(
                choice.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10 * widthScale,
                  fontWeight: FontWeight.w500,
                  height: 1.3,
                  color: Colors.white,
                ),
              ),
            ),
          ],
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

class _NightModeToggle extends StatelessWidget {
  const _NightModeToggle({
    required this.widthScale,
    required this.heightScale,
    required this.stayAllNight,
    required this.behaviourChosen,
    required this.onChanged,
  });

  final double widthScale;
  final double heightScale;
  final bool stayAllNight;
  final bool behaviourChosen;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final h = 45 * heightScale;
    return Container(
      height: h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14 * widthScale),
        color: Colors.transparent,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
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
                      gradient: behaviourChosen && stayAllNight
                          ? LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [
                                const Color(0xFF0E0139).withOpacity(0.7),
                                const Color(0xFF0E0139).withOpacity(0.7),
                              ],
                            )
                          : null,
                      color: behaviourChosen && stayAllNight
                          ? null
                          : Colors.transparent,
                    ),
                    child: Center(
                      child: Text(
                        'Stay All Night',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11.5 * widthScale,
                          fontWeight: behaviourChosen && stayAllNight
                              ? FontWeight.w500
                              : FontWeight.w400,
                          color: Colors.white.withValues(
                            alpha: behaviourChosen && stayAllNight
                                ? 1
                                : 0.75,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Container(
              width: 1,
              height: h * 0.6,
              color: Colors.white.withValues(alpha: 0.25),
            ),
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => onChanged(false),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: behaviourChosen && !stayAllNight
                          ? LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                const Color(0xFF0E0139).withOpacity(0.7),
                                const Color(0xFF0E0139).withOpacity(0.7),
                              ],
                            )
                          : null,
                      color: behaviourChosen && !stayAllNight
                          ? null
                          : Colors.transparent,
                    ),
                    child: Center(
                      child: Text(
                        'Fade after sleep',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11.5 * widthScale,
                          fontWeight: behaviourChosen && !stayAllNight
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: Colors.white.withValues(
                            alpha: behaviourChosen && !stayAllNight
                                ? 0.95
                                : 0.75,
                          ),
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

class _SleepDoneButton extends StatelessWidget {
  const _SleepDoneButton({
    required this.widthScale,
    required this.heightScale,
    required this.isLoading,
    required this.onPressed,
  });

  final double widthScale;
  final double heightScale;
  final bool isLoading;
  final Future<void> Function() onPressed;

  @override
  Widget build(BuildContext context) {
    final height = 55 * heightScale;
    final width = 220 * widthScale;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isLoading
            ? null
            : () {
                unawaited(onPressed());
              },
        borderRadius: BorderRadius.circular(100),
        child: Ink(
          height: height,
          width : width,
          decoration: BoxDecoration(
            image: const DecorationImage(
              image: AssetImage('assets/images/whiteButton.png'),
              fit: BoxFit.fill,
            ),
            borderRadius: BorderRadius.circular(100),
          ),
          child: Align(
            alignment: isLoading ? Alignment.center : const Alignment(0, -0.14),
            child: isLoading
                ? SizedBox(
                    height: 22 * widthScale,
                    width: 22 * widthScale,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.textPrimary,
                    ),
                  )
                : Text(
                    'Done',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15 * widthScale,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                      letterSpacing: 0.2,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _AlarmCard extends StatelessWidget {
  const _AlarmCard({
    required this.widthScale,
    required this.heightScale,
    required this.wakeLabel,
    required this.timeLabel,
    required this.timeSelected,
    required this.onAlarmTimeTap,
  });

  final double widthScale;
  final double heightScale;
  final String wakeLabel;
  final String timeLabel;
  final bool timeSelected;
  final VoidCallback onAlarmTimeTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 18 * widthScale,
        vertical: 12 * heightScale,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18 * widthScale),
       color: const Color(0x330E0139),
        border: Border.all(
          color: const Color(0xFFA1A1A1).withValues(alpha: 0.45),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Text(
            'Alarm',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13 * widthScale,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.95),
            ),
          ),
          SizedBox(height: 6 * heightScale),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onAlarmTimeTap,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 8 * widthScale,
                  vertical: 2 * heightScale,
                ),
                child: Text(
                  timeLabel,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 36 / 2 * widthScale,
                    fontWeight: FontWeight.w700,
                    color: timeSelected
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.45),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: 2 * heightScale),
          Text(
            'Wake me gently',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 15 / 1.2 * widthScale,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              vertical: 10 * heightScale,
              horizontal: 20 * widthScale,
            ),
            child: Divider(
              height: 1,
              thickness: 1,
              color: Colors.white.withValues(alpha: 0.1),
            ),
          ),
          Text(
            wakeLabel,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14 * widthScale,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
