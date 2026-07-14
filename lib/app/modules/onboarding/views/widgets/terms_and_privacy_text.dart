import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:somira/app/modules/terms&privacy/privacy_view.dart';
import 'package:somira/app/modules/terms&privacy/terms_view.dart';

class TermsAndPrivacyText extends StatelessWidget {
  const TermsAndPrivacyText({
    super.key,
    required this.widthScale,
    this.textColor = Colors.black,
    this.fontSize = 11,
    this.textAlign = TextAlign.center,
  });

  final double widthScale;
  final Color textColor;
  final double fontSize;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    return RichText(
      textAlign: textAlign,
      text: TextSpan(
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: fontSize * widthScale,
          color: textColor,
        ),
        children: [
          TextSpan(
            text: 'Terms of Use',
            style: const TextStyle(
              decoration: TextDecoration.underline,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () {
                Get.to(() => TermsView());
              },
          ),
          const TextSpan(text: ' & '),
          TextSpan(
            text: 'Privacy Policy',
            style: const TextStyle(
              decoration: TextDecoration.underline,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () {
                Get.to(() => PrivacyPolicyView());
              },
          ),
        ],
      ),
    );
  }
}