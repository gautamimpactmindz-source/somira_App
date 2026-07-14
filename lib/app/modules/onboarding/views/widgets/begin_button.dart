import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Blur for the **glass** CTA path (no image asset). Primary CTAs read best a
/// bit stronger than list tiles (~**25** vs ~**17** for tiles).
const double kBeginButtonGlassBlurSigma = 25;

class BeginButton extends StatelessWidget {
  const BeginButton({
    super.key,
    required this.onTap,
    required this.gradientColors,
    required this.text,
    this.backgroundImageAsset,
    this.backgroundWidth = 263,
    this.backgroundHeight = 48,
    this.imageLabelColor,
    this.glassBlurSigma = kBeginButtonGlassBlurSigma,
    this.isLoading = false,
  });

  final VoidCallback onTap;
  final List<Color> gradientColors;
  final String text;
  final String? backgroundImageAsset;
  final double backgroundWidth;
  final double backgroundHeight;
  final Color? imageLabelColor;
  final double glassBlurSigma;
  final bool isLoading;

  static const _textStyle = TextStyle(
    fontFamily: 'Inter',
    color: Color(0xFF574E9B),
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.0,
  );

  void _handleTap() {
    if (isLoading) return;
    HapticFeedback.lightImpact();
    onTap();
  }

  @override
  Widget build(BuildContext context) {
    if (backgroundImageAsset != null) {
      final labelStyle = imageLabelColor != null
          ? _textStyle.copyWith(color: imageLabelColor)
          : _textStyle;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: isLoading ? null : _handleTap,
            borderRadius: BorderRadius.circular(24),
            splashColor: Colors.white.withValues(alpha: 0.35),
            highlightColor: Colors.white.withValues(alpha: 0.12),
            child: SizedBox(
              width: backgroundWidth,
              height: backgroundHeight,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      backgroundImageAsset!,
                      fit: BoxFit.fill,
                    ),
                  ),
                  Align(
                    alignment: const Alignment(0, -0.18),
                    child: Opacity(
                      opacity: isLoading ? 0.35 : 1,
                      child: Text(
                        text,
                        textAlign: TextAlign.center,
                        style: labelStyle,
                      ),
                    ),
                  ),
                  if (isLoading)
                    Positioned.fill(
                      child: Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: labelStyle.color,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: glassBlurSigma,
            sigmaY: glassBlurSigma,
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              color: Colors.white.withValues(alpha: 0.16),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.7),
                width: 0.8,
              ),
            ),
            child: SizedBox(
              width: 283,
              height: 50,
              child: ElevatedButton(
                onPressed: isLoading ? null : _handleTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  shadowColor: Colors.transparent,
                  elevation: 0,
                  surfaceTintColor: Colors.transparent,
                  splashFactory: InkRipple.splashFactory,
                  animationDuration: const Duration(milliseconds: 100),
                  side: const BorderSide(
                    color: Colors.transparent,
                    width: 0,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Opacity(
                      opacity: isLoading ? 0.35 : 1,
                      child: Text(
                        text,
                        textAlign: TextAlign.center,
                        style: _textStyle,
                      ),
                    ),
                    if (isLoading)
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: _textStyle.color,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
