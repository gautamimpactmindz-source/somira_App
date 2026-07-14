import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// Visual style for shimmer placeholders (pick what contrasts with the screen).
enum AppShimmerTone {
  /// Deep purple-greys (sleep / night / dark cards).
  dark,

  /// Soft lavender-greys (morning / light purple backgrounds).
  light,

  /// Neutral cool greys (calm tiles, discover chips).
  muted,
}

List<Color> _shimmerColors(AppShimmerTone tone) {
  switch (tone) {
    case AppShimmerTone.dark:
      return [const Color(0xFF2A2645), const Color(0xFF3D3758)];
    case AppShimmerTone.muted:
      return [const Color(0xFFD8D2E4), const Color(0xFFF0ECFA)];
    case AppShimmerTone.light:
      return [const Color(0xFFE8E2F0), const Color(0xFFF8F5FC)];
  }
}

/// Full-area shimmer (e.g. while decoding local image bytes).
class AppShimmerFill extends StatelessWidget {
  const AppShimmerFill({
    super.key,
    this.tone = AppShimmerTone.light,
    this.borderRadius,
  });

  final AppShimmerTone tone;
  final BorderRadiusGeometry? borderRadius;

  @override
  Widget build(BuildContext context) {
    final colors = _shimmerColors(tone);
    final base = colors[0];
    final highlight = colors[1];
    return Shimmer.fromColors(
      baseColor: base,
      highlightColor: highlight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: base,
          borderRadius: borderRadius,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

/// Network image with a shimmer placeholder while bytes load / decode.
class ShimmerNetworkImage extends StatelessWidget {
  const ShimmerNetworkImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.tone = AppShimmerTone.light,
    this.borderRadius,
    this.filterQuality = FilterQuality.low,
    this.errorBuilder,
    this.gaplessPlayback = false,
    this.alignment = Alignment.center,
    this.matchTextDirection = false,
    this.isAntiAlias = false,
  });

  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final AppShimmerTone tone;
  final BorderRadius? borderRadius;
  final FilterQuality filterQuality;
  final ImageErrorWidgetBuilder? errorBuilder;
  final bool gaplessPlayback;
  final Alignment alignment;
  final bool matchTextDirection;
  final bool isAntiAlias;

  Widget _loadingShimmer() {
    final colors = _shimmerColors(tone);
    final base = colors[0];
    final highlight = colors[1];
    final decoration = BoxDecoration(
      color: base,
      borderRadius: borderRadius,
    );

    final box = width != null || height != null
        ? Container(
            width: width,
            height: height,
            decoration: decoration,
          )
        : DecoratedBox(
            decoration: decoration,
            child: const SizedBox.expand(),
          );

    return Shimmer.fromColors(
      baseColor: base,
      highlightColor: highlight,
      child: box,
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget image = Image.network(
      imageUrl,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      filterQuality: filterQuality,
      gaplessPlayback: gaplessPlayback,
      matchTextDirection: matchTextDirection,
      isAntiAlias: isAntiAlias,
      errorBuilder: errorBuilder,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) {
          return child;
        }
        return _loadingShimmer();
      },
    );

    if (borderRadius != null) {
      image = ClipRRect(
        borderRadius: borderRadius!,
        child: image,
      );
    }

    return image;
  }
}
