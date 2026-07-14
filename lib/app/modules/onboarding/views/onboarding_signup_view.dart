import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/onboarding_controller.dart';
import '../../../shared/routing/app_route_observer.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/custom_top_app_bar.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_fonts.dart';
import '../../../shared/validation/ascii_password_input_formatter.dart';
import '../../../shared/validation/input_validators.dart';
import 'widgets/imput_box.dart';
import 'widgets/terms_and_privacy_text.dart';

class OnboardingSignupView extends StatefulWidget {
  const OnboardingSignupView({super.key});

  @override
  State<OnboardingSignupView> createState() => _OnboardingSignupViewState();
}

class _OnboardingSignupViewState extends State<OnboardingSignupView>
    with RouteAware {
  final _confirmPasswordFocus = FocusNode();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void initState() {
    super.initState();
    _confirmPasswordFocus.addListener(_scrollConfirmPasswordIfNeeded);
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    _confirmPasswordFocus.dispose();
    super.dispose();
  }

  void _clearSignupOnLeave() {
    if (Get.isRegistered<OnboardingController>()) {
      Get.find<OnboardingController>().clearSignupForm();
    }
  }

  @override
  void didPushNext() => _clearSignupOnLeave();

  @override
  void didPop() => _clearSignupOnLeave();

  void _scrollConfirmPasswordIfNeeded() {
    if (!_confirmPasswordFocus.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_confirmPasswordFocus.hasFocus) return;
      final fieldContext = _confirmPasswordFocus.context;
      if (fieldContext == null) return;
      Scrollable.ensureVisible(
        fieldContext,
        alignment: 0.42,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OnboardingController>();
    final widthScale = MediaQuery.sizeOf(context).width / 375.0;
    final heightScale = MediaQuery.sizeOf(context).height / 812.0;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: AppBackground.onboarding(
        child: SafeArea(
          top: false,
          left: false,
          right: false,
          bottom: false,
          child: Column(
            children: [
              CustomTopAppBar(
                title: 'Sign Up',
                onBackPressed: Get.back,
              ),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    40 * widthScale,
                    24 * heightScale,
                    40 * widthScale,
                    24,
                  ),
                  child: Column(
                    children: [
                      Text(
                        "Let's get you set up",
                        textAlign: TextAlign.center,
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
                      SizedBox(height: 14 * heightScale),
                      Text(
                        'It only takes a moment',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 17,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 28 * heightScale),
                      GetBuilder<OnboardingController>(
                        builder: (controller) => Column(
                          children: [
                            InputBox(
                              hint: 'Name',
                              widthScale: widthScale,
                              textController: controller.signupNameController,
                              keyboardType: TextInputType.name,
                              maxLength: InputValidators.editProfileNameMaxLength,
                              errorText: controller.signupNameError,
                            ),
                            SizedBox(height: 4 * heightScale),
                            InputBox(
                              hint: 'E-mail',
                              widthScale: widthScale,
                              textController: controller.signupEmailController,
                              keyboardType: TextInputType.emailAddress,
                              errorText: controller.signupEmailError,
                            ),
                            SizedBox(height: 4 * heightScale),
                            InputBox(
                              hint: 'Password',
                              widthScale: widthScale,
                              obscureText: true,
                              textController: controller.signupPasswordController,
                              inputFormatters: asciiPasswordInputFormatters,
                              errorText: controller.signupPasswordError,
                            ),
                            SizedBox(height: 4 * heightScale),
                            InputBox(
                              hint: 'Re-enter Password',
                              widthScale: widthScale,
                              obscureText: true,
                              focusNode: _confirmPasswordFocus,
                              scrollPadding: EdgeInsets.only(
                                bottom: bottomInset > 0 ? bottomInset + 32 : 80,
                              ),
                              textController:
                                  controller.signupConfirmPasswordController,
                              inputFormatters: asciiPasswordInputFormatters,
                              errorText: controller.signupConfirmPasswordError,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 28 * heightScale),
                      Obx(() {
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
                                  const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Color(0xFF756EA8),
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
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                    color: const Color(0xFF756EA8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                      SizedBox(height: 24 * heightScale),
                      Obx(
                        () => _PrimaryButton(
                          widthScale: widthScale,
                          onTap: controller.signUp,
                          isLoading: controller.isSigningUp.value,
                        ),
                      ),
                      SizedBox(height: 16 * heightScale),
                      TermsAndPrivacyText(
                        widthScale: widthScale,
                        textColor: AppColors.textDark,
                      ),
                    ],
                  ),
                ),
              ),
            ],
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
        width: 273 * widthScale,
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
              alignment: const Alignment(0, -0.21),
              child: Text(
                isLoading ? 'Please wait...' : 'Enter your space',
                style: TextStyle(
                  fontFamily: AppFonts.platformFamily,
                  fontWeight: FontWeight.w400,
                  fontSize: 14,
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
