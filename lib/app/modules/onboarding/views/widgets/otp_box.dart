import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../shared/theme/app_colors.dart';

class OtpBox extends StatelessWidget {
  const OtpBox({
    super.key,
    required this.controller,
    this.width = defaultWidth,
    this.height = defaultHeight,
    this.focusNode,
    this.onChanged,
    this.autofocus = false,
  });

  static const defaultWidth = 32.0;
  static const defaultHeight = 52.0;
  static const borderRadius = 8.0;
  static const borderWidth = 0.5;

  final TextEditingController controller;
  final double width;
  final double height;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.textPrimary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: AppColors.textPrimary.withValues(alpha: 0.35),
          width: borderWidth,
        ),
      ),
      alignment: Alignment.center,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        autofocus: autofocus,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.next,
        maxLength: 1,
        textAlign: TextAlign.center,
        textAlignVertical: TextAlignVertical.center,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 18 * (width / defaultWidth),
          fontWeight: FontWeight.w600,
          color: AppColors.textDark,
          height: 1,
        ),
        onChanged: onChanged,
        decoration: const InputDecoration(
          counterText: '',
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: EdgeInsets.zero,
          isDense: true,
        ),
      ),
    );
  }
}
