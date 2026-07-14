import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/validation/ascii_password_input_formatter.dart';

const kResetPasswordTileBackAsset = 'assets/images/tileBck.png';
const kResetPasswordLockIconAsset = 'assets/images/lock.png';

class ResetPasswordFieldLabel extends StatelessWidget {
  const ResetPasswordFieldLabel({
    super.key,
    required this.widthScale,
    required this.label,
  });

  final double widthScale;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 13 * widthScale,
        fontWeight: FontWeight.w400,
        color: AppColors.textDark,
      ),
    );
  }
}

class ResetPasswordField extends StatelessWidget {
  const ResetPasswordField({
    super.key,
    required this.widthScale,
    required this.controller,
    required this.hint,
    required this.obscureText,
    required this.onToggle,
    this.focusNode,
    this.textInputAction = TextInputAction.next,
    this.errorText,
    this.maxLength,
  });

  final double widthScale;
  final TextEditingController controller;
  final String hint;
  final RxBool obscureText;
  final VoidCallback onToggle;
  final FocusNode? focusNode;
  final TextInputAction textInputAction;
  final String? errorText;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    const inputRadius = 1.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Obx(
      () => ClipRRect(
        borderRadius: BorderRadius.circular(inputRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
          child: Container(
            height: 55,
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 18 * widthScale),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(inputRadius),
              image: const DecorationImage(
                image: AssetImage(kResetPasswordTileBackAsset),
                fit: BoxFit.fill,
              ),
            ),
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Image.asset(
                  kResetPasswordLockIconAsset,
                  width: 20 * widthScale,
                  height: 20 * widthScale,
                  fit: BoxFit.contain,
                ),
                SizedBox(width: 10 * widthScale),
                Expanded(
                  child: Transform.translate(
                    offset: Offset(0, -2 * widthScale),
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      obscureText: obscureText.value,
                      textInputAction: textInputAction,
                      maxLength: maxLength,
                      inputFormatters: asciiPasswordInputFormatters,
                      textAlignVertical: TextAlignVertical.center,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14 * widthScale,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textDark,
                      ),
                      decoration: InputDecoration(
                        hintText: hint,
                        hintStyle: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13 * widthScale,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textPrimary.withValues(alpha: 0.85),
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        counterText: '',
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onToggle,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: Icon(
                    obscureText.value
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20 * widthScale,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
        if (errorText != null && errorText!.isNotEmpty) ...[
          SizedBox(height: 6 * widthScale),
          Text(
            errorText!,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11 * widthScale,
              fontWeight: FontWeight.w500,
              color: Colors.red,
              height: 1.2,
            ),
          ),
        ],
      ],
    );
  }
}
