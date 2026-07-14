import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app.dart';
import '../../../shared/controllers/playback_access_controller.dart';
import '../../../shared/services/playback_access_gate.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/playback_lock_badge.dart';
import '../../../shared/layout/system_bottom_inset.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/profile_reactive_scope.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../../../shared/widgets/shimmer_network_image.dart';
import '../controllers/home_controller.dart';
import '../controllers/your_sounds_controller.dart';
import '../models/home_feature_item.dart';
import '../models/home_journey_item.dart';
import '../models/morning_audio_item.dart';
import '../services/home_features_service.dart';
import '../services/home_journeys_service.dart';
class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final homeController = Get.isRegistered<HomeController>()
        ? Get.find<HomeController>()
        : Get.put(HomeController());

    return AppBackground.custom(
      backgroundAsset: 'assets/images/homeBCK.png',
      overlayGradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x00C7BCFF), Color(0x00C7BCFF)],
      ),
      child: SafeArea(
        top: false,
        left: false,
        right: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final widthScale = constraints.maxWidth / 375.0;
            final heightScale = constraints.maxHeight / 880.0;

            final primary = AppColors.subscriptionTextPrimary; // #574E9B
            final soundsText = AppColors.textPrimary; // #41388C

            final bottomInset = appBottomNavBarContentReserve(context);
            final topSafePadding = MediaQuery.paddingOf(context).top;

            return Stack(
              children: [
                SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: EdgeInsets.only(bottom: bottomInset),
                  child: SizedBox(
                    width: constraints.maxWidth,
                    height: math.max(885 * heightScale, constraints.maxHeight),
                    child: Stack(
                      children: [
                        Positioned(
                          top: 76 * heightScale,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ProfileReactiveScope(
                                  builder: (context) => Text(
                                    homeController.welcomeBackLine(),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 16 * widthScale,
                                      fontWeight: FontWeight.w700,
                                      color: primary,
                                    ),
                                  ),
                                ),
                                SizedBox(height: 8 * heightScale),
                                Text(
                                  'What do you need right now?',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12 * widthScale,
                                    fontWeight: FontWeight.w600,
                                    fontFamily: 'Inter',
                                    color: Colors.white,
                                    shadows: const [
                                            Shadow(
                                              color: Color(0x6E000000),
                                              offset: Offset(0, 1),
                                              blurRadius: 3,
                                            ),
                                          ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          top: 150 * heightScale,
                          left: 24 * widthScale,
                          right: 24 * widthScale,
                          child: Container(
                            height: 175 * heightScale,
                            decoration: BoxDecoration(
                              // borderRadius: BorderRadius.circular(18),
                              image: const DecorationImage(
                                image: AssetImage('assets/images/wall.png'),
                                fit: BoxFit.fill,
                              ),
                            ),
                            child: Stack(
                              children: [
                                Positioned(
                                  top: 22 * heightScale,
                                  left: 0,
                                  right: 0,
                                  child: Column(
                                    children: [
                                      Text(
                                        'Your Daily Drift',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 14 * widthScale,
                                          fontWeight: FontWeight.w600,
                                          color: primary,
                                        ),
                                      ),
                                      SizedBox(height: 5 * heightScale),
                                      Text(
                                        'Welcome the day with Calm',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 18 * widthScale,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                          shadows: const [
                                            Shadow(
                                              color: Color(0x6E000000),
                                              offset: Offset(0, 1),
                                              blurRadius: 3,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 35 * heightScale,
                                  child: Center(
                                    child: _HomePillButton(
                                      width: 176 * widthScale,
                                      height: 44 * heightScale,
                                      label: 'Begin',
                                      onTap: () =>
                                          Get.toNamed(AppRoutes.threeMinReset),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          top: 325 * heightScale,
                          left: 20 * widthScale,
                          right: 20 * widthScale,
                          child: _SectionHeader(
                            title: 'Guided Journey',
                            showSeeAll: false,
                            onSeeAll: () {},
                            widthScale: widthScale,
                            heightScale: heightScale,
                          ),
                        ),
                        Positioned(
                          top: 360 * heightScale,
                          left: 20 * widthScale,
                          right: 20 * widthScale,
                          child: FutureBuilder<List<HomeJourneyItem>>(
                            future: HomeJourneysService.instance
                                .fetchJourneys(),
                            builder: (context, snapshot) {
                              const fallbackTitle = '7 Nights of better sleep';
                              final journeys = snapshot.data;
                              final title =
                                  snapshot.hasError ||
                                      journeys == null ||
                                      journeys.isEmpty
                                  ? fallbackTitle
                                  : journeys.first.title;

                              return GetBuilder<PlaybackAccessController>(
                                builder: (_) {
                                  final journeyLocked =
                                      PlaybackAccessGate.isHomeJourneyLocked();
                                  return Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Container(
                                        height: 130 * heightScale,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(18),
                                          image: const DecorationImage(
                                            image: AssetImage(
                                              'assets/images/gdBck.png',
                                            ),
                                            fit: BoxFit.fill,
                                          ),
                                        ),
                                        alignment: Alignment.topCenter,
                                        padding: EdgeInsets.only(
                                          top: 23 * heightScale,
                                        ),
                                        child: Text(
                                          title,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 16 * widthScale,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                            shadows: const [
                                              Shadow(
                                                color: Color(0x6E000000),
                                                offset: Offset(0, 1),
                                                blurRadius: 3,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      PlaybackLockBadge(
                                        visible: journeyLocked,
                                        size: 18 * widthScale,
                                        padding: EdgeInsets.only(
                                          top: 8 * heightScale,
                                          right: 8 * widthScale,
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              );
                            },
                          ),
                        ),
                        Positioned(
                          top: 420 * heightScale,
                          left: 0,
                          right: 0,
                          // bottom: 20 * heightScale,
                          child: FutureBuilder<List<HomeJourneyItem>>(
                            future: HomeJourneysService.instance
                                .fetchJourneys(),
                            builder: (context, snapshot) {
                              final journeys = snapshot.data;
                              final journeyId = journeys != null &&
                                      journeys.isNotEmpty &&
                                      journeys.first.id.trim().isNotEmpty
                                  ? journeys.first.id.trim()
                                  : AppRoutes.guidedJourneyId;
                              return Center(
                                child: _HomePillButton(
                                  width: 176 * widthScale,
                                  height: 44 * heightScale,
                                  label: 'Get Started',
                                  onTap: () =>
                                      homeController.onGetStartedTap(journeyId),
                                ),
                              );
                            },
                          ),
                        ),
                        Positioned(
                          top: 490 * heightScale,
                          left: 20 * widthScale,
                          right: 20 * widthScale,
                          child: _SectionHeader(
                            title: 'Featured Collection',
                            showSeeAll: false,
                            onSeeAll: () {},
                            widthScale: widthScale,
                            heightScale: heightScale,
                          ),
                        ),
                        Positioned(
                          top: 525 * heightScale,
                          left: 20 * widthScale,
                          right: 20 * widthScale,
                          child: SizedBox(
                            height: 110 * heightScale,
                            child: FutureBuilder<List<HomeFeatureItem>>(
                              future: HomeFeaturesService.instance
                                  .fetchFeatures(),
                              builder: (context, snapshot) {
                                if (snapshot.connectionState ==
                                        ConnectionState.waiting &&
                                    !snapshot.hasData) {
                                  return Row(
                                    children: [
                                      for (var i = 0; i < 3; i++) ...[
                                        if (i != 0)
                                          SizedBox(width: 10 * widthScale),
                                        Expanded(
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(22),
                                              color: Colors.white.withValues(
                                                alpha: 0.10,
                                              ),
                                              border: Border.all(
                                                color: Colors.white,
                                                width: 1,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  );
                                }

                                if (snapshot.hasError || !snapshot.hasData) {
                                  return Row(
                                    children: [
                                      Expanded(
                                        child: _CollectionCard(
                                          widthScale: widthScale,
                                          heightScale: heightScale,
                                          title: 'Restful Week',
                                          description: '7 days of Renewal',
                                          fallbackImageAsset:
                                              'assets/images/restufulweek.png',
                                          onTap: () => Get.toNamed(
                                            AppRoutes.restfulWeek,
                                            arguments: <String, dynamic>{
                                              'sourceTab':
                                                  AppBottomTab.discover,
                                            },
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: 10 * widthScale),
                                      Expanded(
                                        child: _CollectionCard(
                                          widthScale: widthScale,
                                          heightScale: heightScale,
                                          title: 'Stress Relief',
                                          description: 'Ease the mind',
                                          fallbackImageAsset:
                                              'assets/images/stressRelief.png',
                                          onTap: () => Get.toNamed(
                                            AppRoutes.stressRelief,
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: 10 * widthScale),
                                      Expanded(
                                        child: _CollectionCard(
                                          widthScale: widthScale,
                                          heightScale: heightScale,
                                          title: 'Deep Focus',
                                          description: 'Boost Concentration',
                                          fallbackImageAsset:
                                              'assets/images/deepFocus.png',
                                          onTap: () =>
                                              Get.toNamed(AppRoutes.deepFocus),
                                        ),
                                      ),
                                    ],
                                  );
                                }

                                final ranked = homeController.rankHomeFeatureItems(
                                  snapshot.data!,
                                );
                                final top3 = ranked.take(3).toList();

                                while (top3.length < 3) {
                                  top3.add(
                                    const HomeFeatureItem(
                                      id: '',
                                      title: '',
                                      description: '',
                                      bgImageUrl: '',
                                      isPremium: false,
                                    ),
                                  );
                                }

                                return Row(
                                  children: [
                                    for (var i = 0; i < 3; i++) ...[
                                      if (i != 0)
                                        SizedBox(width: 10 * widthScale),
                                      Expanded(
                                        child: _collectionSlot(
                                          controller: homeController,
                                          widthScale: widthScale,
                                          heightScale: heightScale,
                                          feature: top3[i],
                                        ),
                                      ),
                                    ],
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                        Positioned(
                          top: 650 * heightScale,
                          left: 20 * widthScale,
                          right: 20 * widthScale,
                          child: Text(
                            'Your Sounds',
                            style: TextStyle(
                              fontSize: 16 * widthScale,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Positioned(
                          top: 680 * heightScale,
                          left: 20 * widthScale,
                          right: 20 * widthScale,
                          child: SizedBox(
                            height: 120 * heightScale,
                            child: _YourSoundsHost(
                              child: _YourSoundsStrip(
                                widthScale: widthScale,
                                heightScale: heightScale,
                                labelColor: soundsText,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: topSafePadding + 8 * heightScale,
                  right: 8 * widthScale,
                  child: IconButton(
                    onPressed: () {},
                    icon: Icon(
                      Icons.more_vert,
                      color: primary,
                      size: 26 * widthScale,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

const _kSoundCardImageAssets = [
  'assets/images/ocean.png',
  'assets/images/dBreeze.png',
  'assets/images/dNight.png',
   'assets/images/dCalmPink.png',
  'assets/images/rainG.png',
  'assets/images/dFire.png',
 
];

class _YourSoundsHost extends StatefulWidget {
  const _YourSoundsHost({required this.child});

  final Widget child;

  @override
  State<_YourSoundsHost> createState() => _YourSoundsHostState();
}

class _YourSoundsHostState extends State<_YourSoundsHost> {
  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<YourSoundsController>()) {
      Get.put(YourSoundsController());
    }
  }

  @override
  void dispose() {
    if (Get.isRegistered<YourSoundsController>()) {
      unawaited(Get.find<YourSoundsController>().stopForNavigation());
      Get.delete<YourSoundsController>();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _YourSoundsStrip extends StatelessWidget {
  const _YourSoundsStrip({
    required this.widthScale,
    required this.heightScale,
    required this.labelColor,
  });

  final double widthScale;
  final double heightScale;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<YourSoundsController>(
      builder: (controller) => GetBuilder<PlaybackAccessController>(
        builder: (_) => FutureBuilder<List<MorningAudioItem>>(
        future: controller.itemsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return Center(
              child: SizedBox(
                width: 28 * widthScale,
                height: 28 * widthScale,
                child: const CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          }

          final items = snapshot.hasError || snapshot.data == null
              ? <MorningAudioItem>[]
              : snapshot.data!;

          if (items.isEmpty) {
            return Center(
              child: Text(
                'Sounds unavailable',
                style: TextStyle(
                  fontSize: 12 * widthScale,
                  color: labelColor.withValues(alpha: 0.7),
                ),
              ),
            );
          }

          return ListView.separated(
            primary: false,
            physics: const BouncingScrollPhysics(),
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (context, index) =>
                SizedBox(width: 2 * widthScale),
            itemBuilder: (context, index) {
              final item = items[index];
              final asset =
                  _kSoundCardImageAssets[index % _kSoundCardImageAssets.length];
              final locked = PlaybackAccessGate.isSoundLocked(item.name);
              return GestureDetector(
                onTap: () => unawaited(controller.onTap(item)),
                behavior: HitTestBehavior.opaque,
                child: _SoundItemCard(
                  widthScale: widthScale,
                  heightScale: heightScale,
                  label: item.name,
                  labelColor: labelColor,
                  imageAsset: asset,
                  isSelected: controller.isSelectedItem(item.id),
                  isLoading: controller.isLoadingItem(item.id),
                  isLocked: locked,
                ),
              );
            },
          );
        },
      ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.onSeeAll,
    required this.widthScale,
    required this.heightScale,
    this.showSeeAll = true,
  });

  final String title;
  final VoidCallback onSeeAll;
  final double widthScale;
  final double heightScale;
  final bool showSeeAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 16 * widthScale,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        if (showSeeAll)
          GestureDetector(
            onTap: onSeeAll,
            child: Row(
              children: [
                Text(
                  'see all',
                  style: TextStyle(
                    fontSize: 14 * widthScale,
                    fontWeight: FontWeight.w400,
                    color: AppColors.subscriptionTextPrimary,
                  ),
                ),
                SizedBox(width: 6 * widthScale),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 14 * widthScale,
                  color: AppColors.subscriptionTextPrimary,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

Widget _collectionSlot({
  required HomeController controller,
  required double widthScale,
  required double heightScale,
  required HomeFeatureItem feature,
}) {
  if (feature.title.isEmpty || feature.bgImageUrl.isEmpty) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: Colors.white.withValues(alpha: 0.08),
        border: Border.all(color: Colors.white, width: 1),
      ),
    );
  }

  return GetBuilder<PlaybackAccessController>(
    builder: (_) {
      final locked = PlaybackAccessGate.isHomeFeatureLocked();
      return _CollectionCard(
        widthScale: widthScale,
        heightScale: heightScale,
        title: feature.title,
        description: feature.description,
        imageUrl: feature.bgImageUrl,
        fallbackImageAsset: controller.fallbackAssetForFeatureTitle(feature.title),
        isLocked: locked,
        onTap: feature.id.isEmpty
            ? null
            : () {
                PlaybackAccessGate.interceptIfLocked(
                  locked: locked,
                  onAllowed: () => Get.toNamed(
                    AppRoutes.restfulWeek,
                    arguments: <String, dynamic>{
                      'featureId': feature.id,
                      'title': feature.title,
                      'sourceTab': AppBottomTab.discover,
                    },
                  ),
                );
              },
      );
    },
  );
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({
    required this.widthScale,
    required this.heightScale,
    required this.title,
    required this.description,
    this.imageUrl,
    required this.fallbackImageAsset,
    this.isLocked = false,
    this.onTap,
  });

  final double widthScale;
  final double heightScale;
  final String title;
  final String description;
  final String? imageUrl;
  final String fallbackImageAsset;
  final bool isLocked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              height: 106 * heightScale,
              width: 105 * widthScale,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white, width: 0.5),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildImage(),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Colors.transparent],
                          stops: const [0.45, 1.0],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 8 * widthScale,
                    right: 8 * widthScale,
                    top: 27 * heightScale,
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11 * widthScale,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        shadows: const [
                          Shadow(
                            color: Color(0xFF574E9B),
                            offset: Offset.zero,
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ),
                  PlaybackLockBadge(
                    visible: isLocked,
                    size: 14 * widthScale,
                    padding: EdgeInsets.only(
                      top: 6 * heightScale,
                      right: 6 * widthScale,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImage() {
    final url = imageUrl?.trim() ?? '';
    if (url.isEmpty) {
      return Image.asset(
        fallbackImageAsset,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.high,
      );
    }

    return ShimmerNetworkImage(
      imageUrl: url,
      fit: BoxFit.fill,
      filterQuality: FilterQuality.high,
      tone: AppShimmerTone.dark,
      errorBuilder: (context, error, stackTrace) {
        return Image.asset(
          fallbackImageAsset,
          fit: BoxFit.fill,
          filterQuality: FilterQuality.high,
        );
      },
    );
  }
}

class _SoundItemCard extends StatelessWidget {
  const _SoundItemCard({
    required this.widthScale,
    required this.heightScale,
    required this.label,
    required this.labelColor,
    required this.imageAsset,
    this.isSelected = false,
    this.isLoading = false,
    this.isLocked = false,
  });

  final double widthScale;
  final double heightScale;
  final String label;
  final Color labelColor;
  final String imageAsset;
  final bool isSelected;
  final bool isLoading;
  final bool isLocked;

  @override
  Widget build(BuildContext context) {
    final tileSize = 75 * widthScale;
    return SizedBox(
      width: tileSize,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: tileSize,
            height: tileSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.5),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    imageAsset,
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.high,
                  ),
                  if (isLoading)
                    Center(
                      child: SizedBox(
                        width: 22 * widthScale,
                        height: 22 * widthScale,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  PlaybackLockBadge(
                    visible: isLocked,
                    size: 14 * widthScale,
                    padding: EdgeInsets.all(4 * widthScale),
                  ),
                ],
              ),
            ),
          ),
         // SizedBox(height: 1 * heightScale),
          SizedBox(
            height: 16 * heightScale,
            child: Center(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.visible,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11 * widthScale,
                  fontWeight: FontWeight.w500,
                  color: labelColor,
                  height: 1.0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomePillButton extends StatelessWidget {
  const _HomePillButton({
    required this.width,
    required this.height,
    required this.label,
    required this.onTap,
  });

  final double width;
  final double height;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: width,
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            begin: Alignment(0, -1),
            end: Alignment(0, 1),
            colors: [Color(0xFFF4EBFA), Color(0xFFE3D8F2)],
            stops: [0.1094, 0.8733],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x30000000),
              offset: Offset(0, 4),
              blurRadius: 4,
            ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.subscriptionTextPrimary,
          ),
        ),
      ),
    );
  }
}
