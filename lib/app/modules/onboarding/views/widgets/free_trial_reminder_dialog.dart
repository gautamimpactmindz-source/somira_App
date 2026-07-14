import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../shared/theme/app_colors.dart';
import 'begin_button.dart';

void showFreeTrialReminderDialog({
  required bool isNight,
  required VoidCallback onContinue,
  required VoidCallback onSubscribe,
  required FreeTrialReminderKind kind,
}) {
  Get.dialog<void>(
    FreeTrialReminderDialog(
      isNight: isNight,
      kind: kind,
      onContinue: () {
        Get.back<void>();
        onContinue();
      },
      onSubscribe: () {
        Get.back<void>();
        onSubscribe();
      },
    ),
    barrierDismissible: true,
    barrierColor:
        isNight ? const Color(0x55000000) : const Color(0x33000000),
  );
}

enum FreeTrialReminderKind {
  /// New or onboarding users — subscription pitch without "trial over" wording.
  subscribePrompt,

  /// Returning users whose free trial has fully ended.
  trialExpired,
}

class FreeTrialReminderDialog extends StatelessWidget {
  const FreeTrialReminderDialog({
    super.key,
    required this.isNight,
    required this.kind,
    required this.onContinue,
    required this.onSubscribe,
  });

  final bool isNight;
  final FreeTrialReminderKind kind;
  final VoidCallback onContinue;
  final VoidCallback onSubscribe;

  String get _title {
    switch (kind) {
      case FreeTrialReminderKind.subscribePrompt:
        return 'Subscribe to enjoy seamless benefits';
      case FreeTrialReminderKind.trialExpired:
        return 'Your free trial has ended';
    }
  }

  static const _daySubscribeGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFF5A4EE4),
      Color(0xFFB582E5),
    ],
  );

  static const _nightSubscribeGradient = LinearGradient(
    begin: Alignment.centerRight,
    end: Alignment.centerLeft,
    colors: [
      Color(0xFF9D5DD7),
      Color(0xFFA6A0CF),
    ],
    stops: [0.1313, 0.9954],
  );

  @override
  Widget build(BuildContext context) {
    final titleColor =
        isNight ? const Color(0xFFE8DDF8) : AppColors.textPrimary;
    final mutedBorder = isNight
        ? Colors.white.withValues(alpha: 0.35)
        : AppColors.textPrimary.withValues(alpha: 0.28);

    final glassTint = isNight
        ? const Color(0x6E241B48)
        : Colors.white.withValues(alpha: 0.42);
    final glassBorder = isNight
        ? Colors.white.withValues(alpha: 0.28)
        : Colors.white.withValues(alpha: 0.72);
    final glassShadow = isNight
        ? Colors.black.withValues(alpha: 0.45)
        : const Color(0x1A4A3D8C);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: kBeginButtonGlassBlurSigma * 0.92,
            sigmaY: kBeginButtonGlassBlurSigma * 0.92,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              color: glassTint,
              border: Border.all(color: glassBorder, width: 1),
              boxShadow: [
                BoxShadow(
                  blurRadius: 26,
                  spreadRadius: -4,
                  offset: const Offset(0, 12),
                  color: glassShadow,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                    color: titleColor,
                    shadows: [
                      Shadow(
                        color: Colors.black
                            .withValues(alpha: isNight ? 0.35 : 0.06),
                        blurRadius: isNight ? 8 : 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onContinue,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: titleColor,
                          backgroundColor: isNight
                              ? Colors.white.withValues(alpha: 0.06)
                              : Colors.white.withValues(alpha: 0.22),
                          side: BorderSide(color: mutedBorder, width: 1),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: const Text(
                          'Continue',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: onSubscribe,
                          borderRadius: BorderRadius.circular(20),
                          child: Ink(
                            height: 46,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: isNight
                                  ? _nightSubscribeGradient
                                  : _daySubscribeGradient,
                            ),
                            child: const Center(
                              child: Text(
                                'Subscribe',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
