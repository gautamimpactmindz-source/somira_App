import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/widgets/shimmer_network_image.dart';
import '../../../shared/widgets/custom_top_app_bar.dart';
import '../../home/models/morning_audio_item.dart';
import '../controllers/morning_full_controller.dart';

class MorningFullView extends StatelessWidget {
  const MorningFullView({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MorningFullController>(
      builder: (controller) => LayoutBuilder(
        builder: (context, constraints) {
          final widthScale = constraints.maxWidth / 375.0;
          final heightScale = constraints.maxHeight / 812.0;

          return WillPopScope(
            onWillPop: () async {
              await controller.stopPreviewPlayback();
              return true;
            },
            child: Scaffold(
              backgroundColor: const Color(0xFFF4E9F9),
              body: Stack(
                children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/images/mbckL.png',
                    fit: BoxFit.cover,
                  ),
                ),
                SafeArea(
                  top: false,
                  left: false,
                  right: false,
                  bottom: false,
                  child: Column(
                    children: [
                      CustomTopAppBar(
                        title: 'Morning',
                        onBackPressed: () async {
                          await controller.stopPreviewPlayback();
                          Get.back();
                        },
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(
                            20 * widthScale,
                            8 * heightScale,
                            20 * widthScale,
                            32 * heightScale,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              _SectionTitle(
                                title: 'Select your sound',
                                widthScale: widthScale,
                              ),
                              SizedBox(height: 10 * heightScale),
                              if (controller.loadingRituals)
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: 24 * heightScale,
                                  ),
                                  child: Center(
                                    child: SizedBox(
                                      width: 28 * widthScale,
                                      height: 28 * widthScale,
                                      child: const CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ),
                                )
                              else if (controller.ritualOptions.isEmpty)
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: 16 * heightScale,
                                  ),
                                  child: Center(
                                    child: Text(
                                      controller.ritualsError != null
                                          ? 'Could not load rituals'
                                          : 'No rituals available',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13 * widthScale,
                                        fontWeight: FontWeight.w500,
                                        color: const Color(
                                          0xFF474094,
                                        ).withValues(alpha: 0.85),
                                      ),
                                    ),
                                  ),
                                )
                              else
                                Column(
                                  children: List.generate(
                                    controller.ritualOptions.length,
                                    (i) {
                                      final ritual = controller.ritualOptions[i];
                                      return Padding(
                                        padding: EdgeInsets.zero,
                                        child: _PromptChip(
                                          iconUrl: ritual.imageUrl,
                                          text: ritual.name,
                                          widthScale: widthScale,
                                          selected:
                                              controller.selectedPractiseIndex ==
                                              i,
                                          onTap: () =>
                                              controller.selectPractise(i),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              SizedBox(height: 6 * heightScale),
                              _SectionTitle(
                                title: 'Select your sound',
                                widthScale: widthScale,
                              ),
                              SizedBox(height: 10 * heightScale),
                              if (controller.loadingSounds)
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: 20 * heightScale,
                                  ),
                                  child: Center(
                                    child: SizedBox(
                                      width: 28 * widthScale,
                                      height: 28 * widthScale,
                                      child: const CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ),
                                )
                              else if (controller.morningSounds.isEmpty)
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: 16 * heightScale,
                                  ),
                                  child: Center(
                                    child: Text(
                                      controller.soundsError != null
                                          ? 'Could not load sounds'
                                          : 'No sounds available',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13 * widthScale,
                                        fontWeight: FontWeight.w500,
                                        color: const Color(
                                          0xFF474094,
                                        ).withValues(alpha: 0.85),
                                      ),
                                    ),
                                  ),
                                )
                              else
                                _SoundGrid(
                                  widthScale: widthScale,
                                  heightScale: heightScale,
                                  items: controller.morningSounds,
                                  imageForIndex: controller.imageAssetForIndex,
                                  selectedIndex: controller.selectedSoundIndex,
                                  loadingSoundId: controller.loadingSoundId,
                                  onCircleTap: controller.onSoundCircleTap,
                                ),
                              SizedBox(height: 43 * heightScale),
                              _LineTitle(
                                title: "How you’d like to rise",
                                widthScale: widthScale,
                              ),
                              SizedBox(height: 20 * heightScale),
                              if (controller.loadingSessions)
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: 24 * heightScale,
                                  ),
                                  child: Center(
                                    child: SizedBox(
                                      width: 28 * widthScale,
                                      height: 28 * widthScale,
                                      child: const CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ),
                                )
                              else if (controller.sessions.isEmpty)
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: 16 * heightScale,
                                  ),
                                  child: Center(
                                    child: Text(
                                      controller.sessionsError != null
                                          ? 'Could not load rise options'
                                          : 'No sessions available',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13 * widthScale,
                                        fontWeight: FontWeight.w500,
                                        color: const Color(
                                          0xFF474094,
                                        ).withValues(alpha: 0.85),
                                      ),
                                    ),
                                  ),
                                )
                              else
                                Column(
                                  children: List.generate(
                                    controller.sessions.length,
                                    (i) {
                                      final s = controller.sessions[i];
                                      final active =
                                          i == controller.selectedDurationIndex;
                                      return GestureDetector(
                                        onTap: () =>
                                            controller.selectDuration(i),
                                        child: _DurationCard(
                                          widthScale: widthScale,
                                          heightScale: heightScale,
                                          title: s.displayName,
                                          subtitle: s.displayMode,
                                          minutesLabel: s.minutesLabel,
                                          active: active,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              SizedBox(height: 5 * heightScale),
                              _PrimaryButton(
                                widthScale: widthScale,
                                heightScale: heightScale,
                                text: controller.isSaving
                                    ? 'Saving...'
                                    : 'Save morning ritual',
                                onPressed: controller.saveMorningRitual,
                              ),
                              SizedBox(height: 40 * heightScale),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.widthScale});

  final String title;
  final double widthScale;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 16 * widthScale,
        fontWeight: FontWeight.w700,
        color: const Color(0xFF765D7F),
      ),
    );
  }
}

class _LineTitle extends StatelessWidget {
  const _LineTitle({required this.title, required this.widthScale});

  final String title;
  final double widthScale;

  @override
  Widget build(BuildContext context) {
    const lineColor = Color(0xFF765D7F);
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0x00000000), lineColor],
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 12 * widthScale),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 18 * widthScale,
              fontWeight: FontWeight.w600,
              color: lineColor,
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: 1,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [lineColor, Color(0x00000000)],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PromptChip extends StatelessWidget {
  const _PromptChip({
    required this.iconUrl,
    required this.text,
    required this.widthScale,
    required this.selected,
    required this.onTap,
  });

  final String iconUrl;
  final String text;
  final double widthScale;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = 20 * widthScale;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          height: 66 * widthScale,
          decoration: BoxDecoration(
            image: const DecorationImage(
              image: AssetImage('assets/images/tileBckS.png'),
              fit: BoxFit.fill,
            ),
            borderRadius: BorderRadius.circular(radius),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.5),
                      blurRadius: 10,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(width: 19 * widthScale),
              ClipRRect(
                borderRadius: BorderRadius.circular(8 * widthScale),
                child: ShimmerNetworkImage(
                  imageUrl: iconUrl,
                  width: 33 * widthScale,
                  height: 33 * widthScale,
                  fit: BoxFit.contain,
                  tone: AppShimmerTone.light,
                  errorBuilder: (_, _, _) => Icon(
                    Icons.music_note_rounded,
                    size: 24 * widthScale,
                    color: const Color(0xFF765D7F),
                  ),
                ),
              ),
              SizedBox(width: 10 * widthScale),
              Expanded(
                child: Transform.translate(
                  offset: Offset(0, -2 * widthScale),
                  child: Text(
                    text,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14 * widthScale,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF765D7F),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 16 * widthScale),
            ],
          ),
        ),
      ),
    );
  }
}

class _SoundGrid extends StatelessWidget {
  const _SoundGrid({
    required this.widthScale,
    required this.heightScale,
    required this.items,
    required this.imageForIndex,
    required this.selectedIndex,
    required this.loadingSoundId,
    required this.onCircleTap,
  });

  final double widthScale;
  final double heightScale;
  final List<MorningAudioItem> items;
  final String Function(int index) imageForIndex;
  final int selectedIndex;
  final String? loadingSoundId;
  final Future<void> Function(int index) onCircleTap;

  @override
  Widget build(BuildContext context) {
    const tile = 110.0;
    final cellW = tile * widthScale;
    final gap = 0 * widthScale;
    final rowCount = (items.length / 3).ceil();

    return Column(
      children: [
        for (var r = 0; r < rowCount; r++) ...[
          if (r > 0) SizedBox(height: 6 * heightScale),
          _SoundRow(
            startIndex: r * 3,
            cellW: cellW,
            gap: gap,
            items: items,
            imageForIndex: imageForIndex,
            selectedIndex: selectedIndex,
            loadingSoundId: loadingSoundId,
            onCircleTap: onCircleTap,
            widthScale: widthScale,
          ),
        ],
      ],
    );
  }
}

class _SoundRow extends StatelessWidget {
  const _SoundRow({
    required this.startIndex,
    required this.cellW,
    required this.gap,
    required this.items,
    required this.imageForIndex,
    required this.selectedIndex,
    required this.loadingSoundId,
    required this.onCircleTap,
    required this.widthScale,
  });

  final int startIndex;
  final double cellW;
  final double gap;
  final List<MorningAudioItem> items;
  final String Function(int index) imageForIndex;
  final int selectedIndex;
  final String? loadingSoundId;
  final Future<void> Function(int index) onCircleTap;
  final double widthScale;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
  mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var c = 0; c < 3; c++) ...[
            if (c > 0) SizedBox(width: gap),
            if (startIndex + c < items.length)
              _SoundTile(
                size: cellW,
                label: items[startIndex + c].name,
                fallbackAsset: imageForIndex(startIndex + c),
                iconUrl: items[startIndex + c].audioIconUrl,
                selected: selectedIndex == startIndex + c &&
                    loadingSoundId != items[startIndex + c].id,
                isLoading: loadingSoundId == items[startIndex + c].id,
                widthScale: widthScale,
                onTap: () => unawaited(onCircleTap(startIndex + c)),
              )
            else
              SizedBox(width: cellW),
          ],
        ],
      ),
    );
  }
}

class _SoundTile extends StatelessWidget {
  const _SoundTile({
    required this.size,
    required this.label,
    required this.fallbackAsset,
    required this.iconUrl,
    required this.selected,
    required this.isLoading,
    required this.widthScale,
    required this.onTap,
  });

  final double size;
  final String label;
  final String fallbackAsset;
  final String iconUrl;
  final bool selected;
  final bool isLoading;
  final double widthScale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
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
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.5),
                          blurRadius: 8,
                          spreadRadius: 0.1,
                        ),
                      ]
                    : null,
              ),
              child: ClipOval(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (iconUrl.isNotEmpty)
                      ShimmerNetworkImage(
                        imageUrl: iconUrl,
                        width: size,
                        height: size,
                        fit: BoxFit.cover,
                        tone: AppShimmerTone.light,
                        borderRadius: BorderRadius.circular(size / 2),
                        errorBuilder: (context, error, stackTrace) =>
                            Image.asset(
                          fallbackAsset,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              ColoredBox(
                            color: Colors.white.withValues(alpha: 0.08),
                            child: Icon(
                              Icons.music_note_rounded,
                              color: const Color(0xFF765D7F),
                              size: size * 0.72,
                            ),
                          ),
                        ),
                      )
                    else
                      Image.asset(
                        fallbackAsset,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            ColoredBox(
                          color: Colors.white.withValues(alpha: 0.08),
                          child: Icon(
                            Icons.music_note_rounded,
                            color: const Color(0xFF765D7F),
                            size: size * 0.72,
                          ),
                        ),
                      ),
                    if (isLoading)
                      Center(
                        child: SizedBox(
                          width: size * 0.28,
                          height: size * 0.28,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            //SizedBox(height: 8 * widthScale),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11 * widthScale,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF765D7F),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DurationCard extends StatelessWidget {
  const _DurationCard({
    required this.widthScale,
    required this.heightScale,
    required this.title,
    required this.subtitle,
    required this.minutesLabel,
    required this.active,
  });

  final double widthScale;
  final double heightScale;
  final String title;
  final String subtitle;
  final String minutesLabel;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(15);
    const titleColor = Color(0xFF765D7F);
    return Padding(
      padding: EdgeInsets.only(
        bottom: active ? 10 * heightScale : 6 * heightScale,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        shadowColor: Colors.transparent,
        child: Container(
          constraints: BoxConstraints(minHeight: 90 * heightScale),
          padding: EdgeInsets.fromLTRB(
            18 * widthScale,
            16 * heightScale,
            16 * widthScale,
            18 * heightScale,
          ),
          decoration: BoxDecoration(
            image: const DecorationImage(
              image: AssetImage('assets/images/tileBck.png'),
              fit: BoxFit.fill,
            ),
            borderRadius: radius,
            boxShadow: active
                ? [
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.5),
                      blurRadius: 15,
                      spreadRadius: 0.5,
                    ),
                  ]
                : null,
          ),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14 * widthScale,
                            fontWeight: FontWeight.w600,
                            color: titleColor,
                          ),
                        ),
                        SizedBox(height: 6 * heightScale),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11 * widthScale,
                            fontWeight: FontWeight.w400,
                            color: titleColor.withValues(alpha: 0.88),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    minutesLabel,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14 * widthScale,
                      fontWeight: FontWeight.w600,
                      color: titleColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.widthScale,
    required this.heightScale,
    required this.text,
    required this.onPressed,
  });

  final double widthScale;
  final double heightScale;
  final String text;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = 10 * widthScale;
    return Center(
      child: GestureDetector(
        onTap: onPressed,
        behavior: HitTestBehavior.opaque,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: SizedBox(
            width: 325 * widthScale,
            height: 60 * heightScale,
            child: Stack(
              alignment: const Alignment(0, -0.2),
              children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/images/mSave.png',
                    fit: BoxFit.fill,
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
