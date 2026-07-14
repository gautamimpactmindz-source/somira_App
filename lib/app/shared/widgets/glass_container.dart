import 'dart:ui';

import 'package:flutter/material.dart';

/// Glass surface: backdrop blur + **fully transparent** fill, **0.5px solid
/// #FFF** rim by default, optional inner top highlight. Prefer handling
/// large elevation outside (e.g. bottom-weighted shadow) via the parent;
/// [boxShadow] here is optional for a very soft lift.
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    required this.borderRadius,
    this.blurSigma = 17,
    this.useBackdropBlur = true,
    this.borderWidth = 0.5,
    this.borderColor,
    this.boxShadow,
    this.showInnerTopHighlight = false,
    this.topHighlightFraction = 0.38,
    this.topHighlightPeakAlpha = 0.10,
  });

  final Widget child;
  final double borderRadius;

  /// List-row / tile tier: **15–20** reads well over busy backgrounds; primary
  /// CTAs often use **~25**. Set [useBackdropBlur] false to skip blur entirely.
  final double blurSigma;
  final bool useBackdropBlur;
  final double borderWidth;
  final Color? borderColor;
  final List<BoxShadow>? boxShadow;

  /// Soft inner light along the top edge (under [child]).
  final bool showInnerTopHighlight;
  final double topHighlightFraction;
  final double topHighlightPeakAlpha;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(borderRadius);
    final border = Border.all(
      color: borderColor ?? const Color(0xFFFFFFFF),
      width: borderWidth,
    );

    final hiFrac = topHighlightFraction.clamp(0.12, 0.55);

    final fill = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        color: Colors.transparent,
        border: border,
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final hi = (c.maxHeight * hiFrac).clamp(1.0, c.maxHeight);
          return Stack(
            fit: StackFit.passthrough,
            children: [
              if (showInnerTopHighlight)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: hi,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(borderRadius),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white
                                .withValues(alpha: topHighlightPeakAlpha),
                            Colors.white.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              child,
            ],
          );
        },
      ),
    );

    final clipped = ClipRRect(
      borderRadius: r,
      child: !useBackdropBlur || blurSigma <= 0
          ? fill
          : BackdropFilter(
              filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
              child: fill,
            ),
    );

    final shadows = boxShadow;
    if (shadows == null || shadows.isEmpty) {
      return clipped;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: shadows,
      ),
      child: clipped,
    );
  }
}
