import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/validation/input_validators.dart';
import '../../../../shared/theme/app_fonts.dart';
import '../../controllers/onboarding_controller.dart';
import 'password_strength.dart';
import 'recover_password_button.dart';
import 'reset_password_field.dart';

const kResetPasswordGlassBackAsset = 'assets/images/backGlass.png';
const kResetPasswordKeyIconAsset = 'assets/images/key.png';

class ResetPasswordGlassCard extends StatelessWidget {
  const ResetPasswordGlassCard({
    super.key,
    required this.widthScale,
    required this.heightScale,
    required this.controller,
    required this.strength,
    this.confirmPasswordFocusNode,
    this.confirmPasswordFieldKey,
  });

  final double widthScale;
  final double heightScale;
  final OnboardingController controller;
  final PasswordStrength strength;
  final FocusNode? confirmPasswordFocusNode;
  final Key? confirmPasswordFieldKey;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(
          24 * widthScale,
          28 * heightScale,
          24 * widthScale,
          28 * heightScale,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          image: const DecorationImage(
            image: AssetImage(kResetPasswordGlassBackAsset),
            fit: BoxFit.fill,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 20 * heightScale),
            Center(
              child: Container(
                width: 48 * widthScale,
                height: 48 * widthScale,
                decoration: BoxDecoration(
                  color: AppColors.subscriptionAccent.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Image.asset(
                  kResetPasswordKeyIconAsset,
                  width: 24 * widthScale,
                  height: 24 * widthScale,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            SizedBox(height: 18 * heightScale),
            Text(
              'Create a new password',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppFonts.platformFamily,
                fontSize: 25* widthScale,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
            SizedBox(height: 12 * heightScale),
            Text(
              'Your password must contain\n8–16 characters',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 15 * widthScale,
                fontWeight: FontWeight.w400,
                height: 1.4,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 24 * heightScale),
            GetBuilder<OnboardingController>(
              builder: (authController) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
            ResetPasswordFieldLabel(
              widthScale: widthScale,
              label: 'New password',
            ),
            SizedBox(height: 8 * heightScale),
            ResetPasswordField(
              widthScale: widthScale,
              controller: controller.newPasswordController,
              hint: 'Enter new password',
              obscureText: controller.hideResetPassword,
              onToggle: controller.toggleResetPasswordVisibility,
              errorText: authController.resetPasswordError,
              maxLength: InputValidators.passwordMaxLength,
            ),
            if (strength.label.isNotEmpty) ...[
              SizedBox(height: 12 * heightScale),
              PasswordStrengthRow(
                widthScale: widthScale,
                label: strength.label,
                filledBars: strength.filledBars,
              ),
            ],
            SizedBox(height: 18 * heightScale),
            ResetPasswordFieldLabel(
              widthScale: widthScale,
              label: 'Confirm password',
            ),
            SizedBox(height: 8 * heightScale),
            KeyedSubtree(
              key: confirmPasswordFieldKey,
              child: ResetPasswordField(
                widthScale: widthScale,
                controller: controller.confirmNewPasswordController,
                hint: 'Confirm new password',
                obscureText: controller.hideConfirmResetPassword,
                onToggle: controller.toggleConfirmResetPasswordVisibility,
                focusNode: confirmPasswordFocusNode,
                textInputAction: TextInputAction.done,
                errorText: authController.confirmResetPasswordError,
                maxLength: InputValidators.passwordMaxLength,
              ),
            ),
                ],
              ),
            ),
            SizedBox(height: 15 * heightScale),
            Obx(
              () => RecoverPasswordButton(
                widthScale: widthScale,
                text: 'Update Password',
                isLoading: controller.isResettingPassword.value,
                onTap: controller.resetPassword,
                matchParentWidth: true,
              ),
            ),
            SizedBox(height: 20 * heightScale),
          ],
        ),
      ),
    );
  }
}
