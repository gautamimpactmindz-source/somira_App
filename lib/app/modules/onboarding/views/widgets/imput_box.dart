import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/validation/prevent_double_space_period_formatter.dart';

class InputBox extends StatelessWidget {
  const InputBox({
    super.key,
    required this.hint,
    required this.widthScale,
    this.obscureText = false,
    this.textController,
    this.focusNode,
    this.scrollPadding,
    this.keyboardType,
    this.inputFormatters,
    this.errorText,
    this.maxLength,
  });

  final String hint;
  final double widthScale;
  final bool obscureText;
  final TextEditingController? textController;
  final FocusNode? focusNode;
  final EdgeInsets? scrollPadding;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? errorText;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    const inputRadius = 22.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
      borderRadius: BorderRadius.circular(inputRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
        child: Container(
          width: 283 * widthScale,
          height: 55,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(inputRadius),
            image: const DecorationImage(
              image: AssetImage('assets/images/tileBck.png'),
              fit: BoxFit.fill,
            ),
          ),
          child: TextField(
            controller: textController,
            focusNode: focusNode,
            scrollPadding: scrollPadding ??
                const EdgeInsets.all(20),
            obscureText: obscureText,
            keyboardType: keyboardType,
            maxLength: maxLength,
            inputFormatters: [
              const PreventDoubleSpacePeriodFormatter(),
              ...?inputFormatters,
            ],
            autocorrect: false,
            smartDashesType: SmartDashesType.disabled,
            smartQuotesType: SmartQuotesType.disabled,
            textAlign: TextAlign.left,
            textAlignVertical: TextAlignVertical.top,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13 * widthScale,
              color: AppColors.textDark,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13 * widthScale,
                color:  AppColors.textDark,
              ),
              border: InputBorder.none,
              isDense: true,
              counterText: '',
              contentPadding: EdgeInsets.only(
                left: 18 * widthScale,
                right: 18 * widthScale,
                top: 14,
              ),
            ),
          ),
        ),
      ),
    ),
        if (errorText != null && errorText!.isNotEmpty) ...[
          SizedBox(height: 4 * widthScale),
          Padding(
            padding: EdgeInsets.only(left: 18 * widthScale, right: 8 * widthScale),
            child: Text(
              errorText!,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11 * widthScale,
                fontWeight: FontWeight.w500,
                color: Colors.red,
                height: 1.2,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
