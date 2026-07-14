import 'package:flutter/material.dart';

import '../theme/app_fonts.dart';

class CustomTopAppBar extends StatelessWidget {
  const CustomTopAppBar({
    super.key,
    required this.title,
    required this.onBackPressed,
    this.horizontalPadding = 16,
    this.titleColor = const Color(0xFF514A97),
    this.titleShadows,
    this.backIconColor = const Color(0xFF7168B5),
    this.contentTopOffset = 0,
  });

  /// Default bar height in the 812pt design.
  static const double preferredHeight = 135;

  /// Scroll/body content should start below the bar plus a small gap.
  static const double bodyContentTop = preferredHeight + 12;

  final String title;
  final VoidCallback onBackPressed;
  final double horizontalPadding;
  final Color titleColor;
  final List<Shadow>? titleShadows;
  final Color backIconColor;
  final double contentTopOffset;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: preferredHeight,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/appBar.png'),
            fit: BoxFit.fill,
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: 70 + contentTopOffset,
              left: 30,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.4),
                    width: 0.8,
                  ),
                ),
                child: IconButton(
                  onPressed: onBackPressed,
                  icon: Icon(
                    Icons.chevron_left_rounded,
                    color: backIconColor,
                  ),
                  iconSize: 18,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ),
            ),
            Positioned(
              top: 77 + contentTopOffset,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: AppFonts.platformFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                    shadows: titleShadows,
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
