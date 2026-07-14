import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/custom_top_app_bar.dart';
import '../controllers/onboarding_controller.dart';
import 'widgets/password_strength.dart';
import 'widgets/reset_password_glass_card.dart';

class ResetPasswordView extends StatefulWidget {
  const ResetPasswordView({super.key});

  @override
  State<ResetPasswordView> createState() => _ResetPasswordViewState();
}

class _ResetPasswordViewState extends State<ResetPasswordView>
    with WidgetsBindingObserver {
  late final OnboardingController _controller;
  final ScrollController _scrollController = ScrollController();
  final FocusNode _confirmPasswordFocusNode = FocusNode();
  final GlobalKey _confirmPasswordFieldKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = Get.find<OnboardingController>();
    _controller.newPasswordController.addListener(_onPasswordChanged);
    _confirmPasswordFocusNode.addListener(_onConfirmPasswordFocusChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.newPasswordController.removeListener(_onPasswordChanged);
    _confirmPasswordFocusNode.removeListener(_onConfirmPasswordFocusChanged);
    _confirmPasswordFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onPasswordChanged() {
    if (mounted) setState(() {});
  }

  void _onConfirmPasswordFocusChanged() {
    if (!_confirmPasswordFocusNode.hasFocus) return;
    _scrollConfirmFieldIntoView();
  }

  @override
  void didChangeMetrics() {
    if (_confirmPasswordFocusNode.hasFocus) {
      _scrollConfirmFieldIntoView();
    }
  }

  void _scrollConfirmFieldIntoView() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_confirmPasswordFocusNode.hasFocus) return;

      final targetContext = _confirmPasswordFieldKey.currentContext;
      if (targetContext == null) return;

      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
        alignment: 0.2,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: AppBackground.onboarding(
        child: SafeArea(
          top: false,
          left: false,
          right: false,
          bottom: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final widthScale = constraints.maxWidth / 375.0;
              final heightScale = constraints.maxHeight / 812.0;
              final strength = evaluatePasswordStrength(
                _controller.newPasswordController.text,
              );

              return Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: CustomTopAppBar(
                      title: 'Reset Password',
                      onBackPressed: Get.back,
                      titleColor: AppColors.textDark,
                      backIconColor: AppColors.textDark,
                    ),
                  ),
                  Positioned(
                    top: 130 * heightScale,
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      physics: const ClampingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        24 * widthScale,
                        0,
                        24 * widthScale,
                        keyboardHeight + (24 * heightScale),
                      ),
                      child: ResetPasswordGlassCard(
                        widthScale: widthScale,
                        heightScale: heightScale,
                        controller: _controller,
                        strength: strength,
                        confirmPasswordFocusNode: _confirmPasswordFocusNode,
                        confirmPasswordFieldKey: _confirmPasswordFieldKey,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
