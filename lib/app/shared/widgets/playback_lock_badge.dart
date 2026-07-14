import 'package:flutter/material.dart';

class PlaybackLockBadge extends StatelessWidget {
  const PlaybackLockBadge({
    super.key,
    required this.visible,
    this.size = 18,
    this.padding = const EdgeInsets.all(6),
  });

  final bool visible;
  final double size;
  final EdgeInsets padding;

  static const _asset = 'assets/images/lock.png';

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    return Positioned(
      top: padding.top,
      right: padding.right,
      child: Image.asset(
        _asset,
        width: size,
        height: size,
        fit: BoxFit.contain,
      ),
    );
  }
}
