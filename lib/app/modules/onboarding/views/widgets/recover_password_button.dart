import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_fonts.dart';

class RecoverPasswordButton extends StatelessWidget {
  const RecoverPasswordButton({
    super.key,
    required this.widthScale,
    required this.onTap,
    required this.isLoading,
    required this.text,
    this.matchParentWidth = false,
  });

  final double widthScale;
  final VoidCallback onTap;
  final bool isLoading;
  final String text;
  final bool matchParentWidth;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: SizedBox(
        width: matchParentWidth ? double.infinity : 283 * widthScale,
        height: 53,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/whiteButton.png',
                fit: BoxFit.fill,
              ),
            ),
            Transform.translate(
              offset: Offset(0, -2 * widthScale),
              child: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      text,
                      style: TextStyle(
                        fontFamily: AppFonts.platformFamily,
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textDark,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}