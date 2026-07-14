import 'dart:ui';

import 'package:flutter/material.dart';

/// Fully transparent glass row: backdrop blur + **0.5px #FFF** border only.
/// Shadow is outside [ClipRRect] so it is not clipped away.
class GlassTile extends StatelessWidget {
  const GlassTile({
    super.key,
    required this.text,
    required this.icon,
    this.borderRadius = 28,
    this.blurSigma = 18,
    this.margin = const EdgeInsets.symmetric(vertical: 10),
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.textStyle = const TextStyle(
      fontSize: 14,
      color: Color(0xFF4B4B8F),
      fontWeight: FontWeight.w500,
    ),
  });

  static const _borderWhite = Color(0xFFFFFFFF);

  final String text;
  final Widget icon;
  final double borderRadius;
  final double blurSigma;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;
  final TextStyle textStyle;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(borderRadius);

    final inner = ClipRRect(
      borderRadius: r,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          margin: margin,
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            color: Colors.transparent,
            border: Border.all(
              color: _borderWhite,
              width: 0.5,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              icon,
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  style: textStyle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: inner,
    );
  }
}
