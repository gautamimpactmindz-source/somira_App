import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';

class PasswordStrength {
  const PasswordStrength({
    required this.label,
    required this.filledBars,
  });

  final String label;
  final int filledBars;
}

PasswordStrength evaluatePasswordStrength(String password) {
  if (password.isEmpty) {
    return const PasswordStrength(label: '', filledBars: 0);
  }

  var score = 0;
  if (password.length >= 8) score++;
  if (RegExp(r'[A-Z]').hasMatch(password)) score++;
  if (RegExp(r'[0-9]').hasMatch(password)) score++;
  if (RegExp(r'[^A-Za-z0-9]').hasMatch(password)) score++;

  if (score <= 1) {
    return const PasswordStrength(label: 'Weak', filledBars: 1);
  }
  if (score == 2) {
    return const PasswordStrength(label: 'Fair', filledBars: 2);
  }
  if (score == 3) {
    return const PasswordStrength(label: 'Good', filledBars: 3);
  }
  return const PasswordStrength(label: 'Strong', filledBars: 4);
}

class PasswordStrengthRow extends StatelessWidget {
  const PasswordStrengthRow({
    super.key,
    required this.widthScale,
    required this.label,
    required this.filledBars,
  });

  final double widthScale;
  final String label;
  final int filledBars;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13 * widthScale,
              fontWeight: FontWeight.w400,
              color: AppColors.textPrimary,
            ),
            children: [
              const TextSpan(text: 'Password strength : '),
              TextSpan(
                text: label,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 8 * widthScale),
        Row(
          children: List.generate(4, (index) {
            final filled = index < filledBars;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: index < 3 ? 6 * widthScale : 0),
                child: Container(
                  height: 4 * widthScale,
                  decoration: BoxDecoration(
                    color: filled
                        ? AppColors.textDark
                        : AppColors.textPrimary.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}
