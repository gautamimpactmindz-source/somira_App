import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_fonts.dart';
import '../../../shared/validation/prevent_double_space_period_formatter.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/custom_top_app_bar.dart';
import '../controllers/onboarding_controller.dart';
import 'widgets/recover_password_button.dart';

class ForgetPasswordView extends StatelessWidget {
  const ForgetPasswordView({super.key});

  static const _glassBackAsset = 'assets/images/backGlass.png';
  static const _msgIconAsset = 'assets/images/msg.png';

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OnboardingController>();

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: MediaQuery.removeViewInsets(
        removeBottom: true,
        context: context,
        child: AppBackground.onboarding(
          child: SafeArea(
            top: false,
            left: false,
            right: false,
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final widthScale = constraints.maxWidth / 375.0;
                final heightScale = constraints.maxHeight / 812.0;

                return Stack(
                  children: [
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: CustomTopAppBar(
                        title: 'Forgot Password',
                        onBackPressed: Get.back,
                        titleColor: AppColors.textDark,
                        backIconColor: AppColors.textDark,
                      ),
                    ),
                    Positioned(
                      top: 130 * heightScale,
                      left: 24 * widthScale,
                      right: 24 * widthScale,
                      child: _ForgotPasswordGlassCard(
                        widthScale: widthScale,
                        heightScale: heightScale,
                        emailController: controller.forgotPasswordEmailController,
                        isLoading: controller.isForgotPasswordLoading,
                        onRecoverTap: controller.forgotPassword,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ForgotPasswordGlassCard extends StatelessWidget {
  const _ForgotPasswordGlassCard({
    required this.widthScale,
    required this.heightScale,
    required this.emailController,
    required this.isLoading,
    required this.onRecoverTap,
  });

  final double widthScale;
  final double heightScale;
  final TextEditingController emailController;
  final RxBool isLoading;
  final VoidCallback onRecoverTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(
          25 * widthScale,
          36 * heightScale,
          25 * widthScale,
          36 * heightScale,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          image: const DecorationImage(
            image: AssetImage(ForgetPasswordView._glassBackAsset),
            fit: BoxFit.fill,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48 * widthScale,
              height: 48 * widthScale,
              decoration: BoxDecoration(
                color: AppColors.subscriptionAccent.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Image.asset(
                ForgetPasswordView._msgIconAsset,
                width: 24 * widthScale,
                height: 24 * widthScale,
                fit: BoxFit.contain,
              ),
            ),
            SizedBox(height: 18 * heightScale),
            Text(
              'Reset your password',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppFonts.platformFamily,
                fontSize: 25 * widthScale,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
            SizedBox(height: 10 * heightScale),
            Text(
              'Enter the email address\nassociated with your account',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 15 * widthScale,
                fontWeight: FontWeight.w400,
                height: 1.4,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 30 * heightScale),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Email address',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13 * widthScale,
                  fontWeight: FontWeight.w400,
                  color: AppColors.textDark,
                ),
              ),
            ),
            SizedBox(height: 8 * heightScale),
            GetBuilder<OnboardingController>(
              builder: (controller) => _ForgotPasswordEmailField(
                widthScale: widthScale,
                controller: emailController,
                errorText: controller.forgotPasswordEmailError,
              ),
            ),
            SizedBox(height: 16 * heightScale),
            Obx(
              () => RecoverPasswordButton(
                widthScale: widthScale,
                isLoading: isLoading.value,
                onTap: onRecoverTap,
                text: 'Recover Password',
                matchParentWidth: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ForgotPasswordEmailField extends StatelessWidget {
  const _ForgotPasswordEmailField({
    required this.widthScale,
    required this.controller,
    this.errorText,
  });

  final double widthScale;
  final TextEditingController controller;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    const inputRadius = 1.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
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
                  image: AssetImage('assets/images/tileBck.png'),
                  fit: BoxFit.fill,
                ),
              ),
              alignment: Alignment.centerLeft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Image.asset(
                    ForgetPasswordView._msgIconAsset,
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
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        autocorrect: false,
                        smartDashesType: SmartDashesType.disabled,
                        smartQuotesType: SmartQuotesType.disabled,
                        inputFormatters: const [
                          PreventDoubleSpacePeriodFormatter(),
                        ],
                        textAlignVertical: TextAlignVertical.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14 * widthScale,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textDark,
                        ),
                        decoration: InputDecoration(
                          hintText: 'you@example.com',
                          hintStyle: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13 * widthScale,
                            fontWeight: FontWeight.w400,
                            color: AppColors.textPrimary.withValues(alpha: 0.85),
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (errorText != null && errorText!.isNotEmpty) ...[
          SizedBox(height: 4 * widthScale),
          Padding(
            padding: EdgeInsets.only(left: 4 * widthScale),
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
