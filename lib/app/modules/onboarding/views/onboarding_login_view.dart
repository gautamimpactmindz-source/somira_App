import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/routing/app_route_observer.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/custom_top_app_bar.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_fonts.dart';
import '../../../shared/validation/ascii_password_input_formatter.dart';
import '../../../shared/validation/input_validators.dart';
import '../controllers/onboarding_controller.dart';
import 'widgets/imput_box.dart';
import 'widgets/terms_and_privacy_text.dart';

class OnboardingLoginView extends StatefulWidget {
  const OnboardingLoginView({super.key});

  @override
  State<OnboardingLoginView> createState() => _OnboardingLoginViewState();
}

class _OnboardingLoginViewState extends State<OnboardingLoginView>
    with RouteAware {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() {
    if (Get.isRegistered<OnboardingController>()) {
      Get.find<OnboardingController>().clearForgotPasswordFlow();
    }
  }

  void _clearLoginOnLeave() {
    if (Get.isRegistered<OnboardingController>()) {
      Get.find<OnboardingController>().clearLoginForm();
    }
  }

  @override
  void didPushNext() => _clearLoginOnLeave();

  @override
  void didPop() => _clearLoginOnLeave();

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
                          title: 'Login',
                          onBackPressed: Get.back,
                        ),
                      ),
                      Positioned(
                        top: 177 * heightScale,
                        left: 0,
                        right: 0,
                        child: Column(
                          children: [
                            Text(
                              "Welcome back",
                              style: TextStyle( 
                                fontFamily: AppFonts.platformFamily,
                                fontSize: 25,
                                fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 14 * heightScale),
                            SizedBox(
                              width: 272 * widthScale,
                              height: 1,
                              child: Container(
                                decoration: const BoxDecoration(
                                  gradient: AppColors.onboardingDividerGradient,
                                ),
                              ),
                            ),
                            SizedBox(height: 16 * heightScale),
                            Text(
                              'Sign in to continue',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 17,
                                fontWeight: FontWeight.w400,
                              color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        left: 47 * widthScale,
                        right: 47 * widthScale,
                        top: 283 * heightScale,
                        //bottom: 66 * heightScale,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GetBuilder<OnboardingController>(
                              builder: (authController) => Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  InputBox(
                                    hint: 'Email',
                                    widthScale: widthScale,
                                    textController:
                                        authController.loginEmailController,
                                    keyboardType: TextInputType.emailAddress,
                                    errorText: authController.loginEmailError,
                                  ),
                                  SizedBox(height: 2 * heightScale),
                                  InputBox(
                                    hint: 'Password',
                                    widthScale: widthScale,
                                    textController:
                                        authController.loginPasswordController,
                                    obscureText: true,
                                    maxLength: InputValidators.passwordMaxLength,
                                    inputFormatters: asciiPasswordInputFormatters,
                                    errorText: authController.loginPasswordError,
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 10 * heightScale),
                            Align(
  alignment: Alignment.center,
  child: GestureDetector(
    onTap: controller.goToForgetPasswordView,
    child: Text(
      'Forgot Password?',
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 22 / 2 * widthScale,
        fontWeight: FontWeight.w500,
        color: AppColors.textDark,
      ),
    ),
  ),
),

 SizedBox(height: 35 * heightScale),
Align(
  alignment: Alignment.center,
  child: GestureDetector(
    onTap: controller.onSignUpPressed,
    child: RichText(
      text: TextSpan(
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 22 / 2 * widthScale,
          fontWeight: FontWeight.w500,
          color: AppColors.textDark,
        ),
        children: [
          const TextSpan(
            text: "Don't have an account? ",
          ),
          TextSpan(
            text: "Sign Up",
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  ),
),
                            SizedBox(height: 75 * heightScale),
                            Obx(
                              () {
                                final busy = controller.isGoogleLoggingIn.value;
                                return GestureDetector(
                                  onTap: busy ? null : controller.logInWithGoogle,
                                  behavior: HitTestBehavior.opaque,
                                  child: Opacity(
                                    opacity: busy ? 0.65 : 1,
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        if (busy)
                                          SizedBox(
                                            width: 14,
                                            height: 14,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: const Color(0xFF756EA8),
                                            ),
                                          )
                                        else
                                          Image.asset(
                                            'assets/images/google.png',
                                            width: 13,
                                            height: 13,
                                            fit: BoxFit.contain,
                                          ),
                                        SizedBox(width: 2 * widthScale),
                                        Text(
                                          busy
                                              ? 'Signing in…'
                                              : 'Continue with Google',
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 13 / 2 * widthScale * 2,
                                            fontWeight: FontWeight.w400,
                                            color: const Color(0xFF756EA8),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                            SizedBox(height: 25 * heightScale),
                            Obx(
  () => GestureDetector(
    onTap: controller.isAppleSigningIn.value
        ? null
        : controller.signInWithApple,
    child: Opacity(
      opacity: controller.isAppleSigningIn.value ? 0.7 : 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
          child: Container(
            width: 263 * widthScale,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              color: const Color(0x1AFFFFFF),
              border: Border.all(
                color: const Color(0xFFFFFFFF),
                width: 0.5,
              ),
            ),
            child: controller.isAppleSigningIn.value
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: const Color(0xFF756EA8),
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.apple,
                        color: Color(0xFF756EA8),
                        size: 20,
                      ),
                      SizedBox(width: 8 * widthScale),
                      Text(
                        'Continue with Apple',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13 / 2 * widthScale * 2,
                          fontWeight: FontWeight.w400,
                          color: const Color(0xFF756EA8),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    ),
  ),
),
                            SizedBox(height: 45 * heightScale),
                            Obx(
                              () => _PrimaryButton(
                                widthScale: widthScale,
                                onTap: controller.logIn,
                                isLoading: controller.isLoggingIn.value,
                              ),
                            ),
                            SizedBox(height: 15 * heightScale),
                            TermsAndPrivacyText(
  widthScale: widthScale,
  textColor: AppColors.textDark,
),
                          ],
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

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.widthScale,
    required this.onTap,
    required this.isLoading,
  });

  final double widthScale;
  final VoidCallback onTap;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: SizedBox(
        width: 269 * widthScale,
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/whiteButton.png',
                fit: BoxFit.fill,
              ),
            ),
            Align(
              alignment: Alignment(0, -0.21),
              child: Text(
              isLoading ? 'Please wait...' : 'Enter your space',
              style: TextStyle(
                fontFamily: AppFonts.platformFamily,
                fontWeight: FontWeight.w400,
                  fontSize: 15 ,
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
