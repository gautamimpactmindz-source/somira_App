import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../shared/theme/app_colors.dart';

class PasswordInputBox extends StatelessWidget {
  const PasswordInputBox({
    super.key,
    required this.hint,
    required this.widthScale,
    required this.controller,
    required this.obscureText,
    required this.onToggle,
  });

  final String hint;
  final double widthScale;
  final TextEditingController controller;
  final RxBool obscureText;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Container(
        height: 56,
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            image: const DecorationImage(
              image: AssetImage('assets/images/tileBck.png'),
              fit: BoxFit.fill,
            ),
          ),
        child: TextField(
          controller: controller,
          obscureText: obscureText.value,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13 * widthScale,
              fontWeight: FontWeight.w400,
              color: AppColors.textDark,
            ),
            border: InputBorder.none,
            contentPadding:
                const EdgeInsets.only(left: 18, right: 18, top: 14),
            suffixIcon: IconButton(
              onPressed: onToggle,
              icon: Icon(
                obscureText.value
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: AppColors.textPrimary,
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }
}