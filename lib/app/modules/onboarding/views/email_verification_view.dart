import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_fonts.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/custom_top_app_bar.dart';
import '../controllers/onboarding_controller.dart';
import 'widgets/otp_box.dart';
import 'widgets/recover_password_button.dart';

class EmailVerificationView extends StatefulWidget {
  const EmailVerificationView({super.key});

  static const _glassBackAsset = 'assets/images/backGlass.png';
  static const _lockIconAsset = 'assets/images/lock.png';

  @override
  State<EmailVerificationView> createState() => _EmailVerificationViewState();
}

class _EmailVerificationViewState extends State<EmailVerificationView> {
  static const _otpCount = OnboardingController.otpLength;
  static const _expirySeconds = 10 * 60;

  late final List<FocusNode> _otpFocusNodes;
  Timer? _expiryTimer;
  int _secondsRemaining = _expirySeconds;

  @override
  void initState() {
    super.initState();
    _otpFocusNodes = List.generate(_otpCount, (_) => FocusNode());
    _startExpiryTimer();
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    for (final node in _otpFocusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _startExpiryTimer() {
    _expiryTimer?.cancel();
    _expiryTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsRemaining <= 0) {
        _expiryTimer?.cancel();
        return;
      }
      setState(() => _secondsRemaining--);
    });
  }

  String get _formattedExpiry {
    final minutes = _secondsRemaining ~/ 60;
    final seconds = _secondsRemaining % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  void _onOtpChanged(int index, String value, OnboardingController controller) {
    if (value.length == 1 && index < _otpCount - 1) {
      _otpFocusNodes[index + 1].requestFocus();
      return;
    }
    if (value.isEmpty && index > 0) {
      _otpFocusNodes[index - 1].requestFocus();
    }
    if (index == _otpCount - 1 && value.length == 1) {
      final otp = controller.enteredOtp;
      if (otp.length == _otpCount) {
        FocusScope.of(context).unfocus();
      }
    }
  }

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
                const otpCount = _otpCount;
                final otpGap = 8 * widthScale;
                final otpBoxWidth = OtpBox.defaultWidth * widthScale;
                final otpBoxHeight = OtpBox.defaultHeight * heightScale;

                return Stack(
                  children: [
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: CustomTopAppBar(
                        title: 'Email Verification',
                        onBackPressed: Get.back,
                        titleColor: AppColors.textDark,
                        backIconColor: AppColors.textDark,
                      ),
                    ),
                    Positioned(
                      top: 130 * heightScale,
                      left: 24 * widthScale,
                      right: 24 * widthScale,
                      child: ClipRRect(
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
                              image: AssetImage(
                                EmailVerificationView._glassBackAsset,
                              ),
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
                                  color: AppColors.subscriptionAccent
                                      .withValues(alpha: 0.14),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Image.asset(
                                  EmailVerificationView._lockIconAsset,
                                  width: 24 * widthScale,
                                  height: 24 * widthScale,
                                  fit: BoxFit.contain,
                                ),
                              ),
                              SizedBox(height: 18 * heightScale),
                              Text(
                                'Verify your email',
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
                                'Enter the 6-digit code sent to your\nemail address',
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
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  for (var i = 0; i < otpCount; i++) ...[
                                    if (i > 0) SizedBox(width: otpGap),
                                    OtpBox(
                                      controller: controller.otpControllers[i],
                                      width: otpBoxWidth,
                                      height: otpBoxHeight,
                                      focusNode: _otpFocusNodes[i],
                                      autofocus: i == 0,
                                      onChanged: (value) => _onOtpChanged(
                                        i,
                                        value,
                                        controller,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              SizedBox(height: 22 * heightScale),
                              Text(
                                "Didn't receive it?",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 13 * widthScale,
                                  fontWeight: FontWeight.w400,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 6 * heightScale),
                              GestureDetector(
                                onTap: () {
                                  controller.resendOtp();
                                  setState(() {
                                    _secondsRemaining = _expirySeconds;
                                  });
                                  _startExpiryTimer();
                                },
                                child: Text(
                                  'Resend Code',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 14 * widthScale,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                              SizedBox(height: 14 * heightScale),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.schedule_rounded,
                                    size: 16 * widthScale,
                                    color: AppColors.textPrimary,
                                  ),
                                  SizedBox(width: 6 * widthScale),
                                  Text(
                                    'Code expires in $_formattedExpiry',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13 * widthScale,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 22 * heightScale),
                              Obx(
                                () => RecoverPasswordButton(
                                  widthScale: widthScale,
                                  isLoading: controller.isVerifyingOtp.value,
                                  onTap: controller.verifyOtp,
                                  text: 'Continue',
                                  matchParentWidth: true,
                                ),
                              ),
                              SizedBox(height: 15 * heightScale),
                            ],
                          ),
                        ),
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
