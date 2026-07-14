import 'dart:async';
import 'dart:ui';
import 'dart:convert';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../../../app.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';
import '../../tabs/views/tabs_root_view.dart';
import '../../home/services/home_journeys_service.dart';
import '../../calm/services/journey_progress_service.dart';
import '../views/widgets/breathing_orb.dart';
import '../views/widgets/free_trial_reminder_dialog.dart';
import '../../../shared/auth/auth_storage.dart';
import '../../../shared/auth/google_auth_service.dart';
import '../../../shared/config/api_config.dart';
import '../../../shared/notifications/push_notification_service.dart';
import '../../../shared/services/app_feedback.dart';
import '../../../shared/services/freemium_paywall_service.dart';
import '../../../shared/services/playback_access_service.dart';
import '../models/goal_model.dart';
import '../models/onboarding_content_model.dart';
import '../models/onboarding_need.dart';
import '../services/onboarding_goals_service.dart';
import '../services/user_preference_storage.dart';
import 'package:somira/app/modules/profile/controllers/profile_controller.dart';
import 'package:somira/app/modules/onboarding/views/forget_password_view.dart';
import 'package:somira/app/modules/onboarding/views/reset_password_view.dart';
import 'package:somira/app/modules/onboarding/views/email_verification_view.dart';
import '../../../shared/validation/input_validators.dart';
import '../../../shared/widgets/glass_action_dialog.dart';

enum _Screen1PostAuthAction {
  goToHome,
  goToScreen4,
}

class _AuthPostResult {
  const _AuthPostResult({required this.ok, this.responseBody = ''});

  final bool ok;
  final String responseBody;
}

class OnboardingController extends GetxController
    with GetSingleTickerProviderStateMixin {
  static const _baseUrl = ApiConfig.apiBaseUrl;

  /// Removes the shared onboarding controller after leaving the flow so the next
  /// visit (e.g. logout) gets a fresh instance. Keeps one [permanent] instance
  /// across screens 1–6 so pushing screen 2 does not dispose the breathing orb.
  static void disposeRegistered() {
    if (Get.isRegistered<OnboardingController>()) {
      Get.delete<OnboardingController>(force: true);
    }
  }

  late final AnimationController breathingController;
  final Rx<OnboardingNeed> selectedNeed = OnboardingNeed.feelCalmAndSteady.obs;
  final RxList<GoalModel> goals = <GoalModel>[].obs;
  final RxBool goalsLoading = false.obs;
  final RxnString goalsError = RxnString();
  final selectedGoalId = Rx<String?>(null);
  bool _goalsFetchRequested = false;
  final RxBool isSigningUp = false.obs;
  final RxBool isLoggingIn = false.obs;
  final RxBool isGoogleLoggingIn = false.obs;
  final RxBool isSavingPreferences = false.obs;
  final RxBool isBeginResetLoading = false.obs;
  final RxnString userPreferenceRecordId = RxnString();
  final RxBool profilePreferencesHydrating = false.obs;
  bool _profilePreferencesLoadInFlight = false;
  String? _apiSavedChoiceId;
  Future<bool>? _screen1UserPreferenceInFlight;
  bool _beginResetNavigationLocked = false;
  bool _screen6PromptShowing = false;
  bool _skipOnboardingAfterScreen3 = false;
  bool _fullOnboardingAfterAuth = false;

  final signupNameController = TextEditingController();
  final signupEmailController = TextEditingController();
  final signupPasswordController = TextEditingController();
  final signupConfirmPasswordController = TextEditingController();
  final loginEmailController = TextEditingController();
  final loginPasswordController = TextEditingController();

  String? signupNameError;
  String? signupEmailError;
  String? signupPasswordError;
  String? signupConfirmPasswordError;
  String? loginEmailError;
  String? loginPasswordError;
  String? forgotPasswordEmailError;
  String? resetPasswordError;
  String? confirmResetPasswordError;

  final isAppleSigningIn = false.obs;

  final forgotPasswordEmailController = TextEditingController();
  final isSendingResetEmail = false.obs;

  static const otpLength = 6;

  final otp1Controller = TextEditingController();
  final otp2Controller = TextEditingController();
  final otp3Controller = TextEditingController();
  final otp4Controller = TextEditingController();
  final otp5Controller = TextEditingController();
  final otp6Controller = TextEditingController();

  List<TextEditingController> get otpControllers => [
        otp1Controller,
        otp2Controller,
        otp3Controller,
        otp4Controller,
        otp5Controller,
        otp6Controller,
      ];

final isVerifyingOtp = false.obs;

 final newPasswordController = TextEditingController();
  final confirmNewPasswordController = TextEditingController();

  final hideResetPassword = true.obs; 
  final hideConfirmResetPassword = true.obs;

  final isResettingPassword = false.obs;

  final isForgotPasswordLoading = false.obs;

final hideLoginPassword = true.obs;

void toggleHideLoginPasswordVisibility() {
  hideLoginPassword.value = !hideLoginPassword.value;
}

void toggleResetPasswordVisibility() {
  hideResetPassword.value = !hideResetPassword.value;
}

void toggleConfirmResetPasswordVisibility() {
  hideConfirmResetPassword.value = !hideConfirmResetPassword.value;
}

void clearForgotPasswordFlow() {
  forgotPasswordEmailController.clear();
  forgotPasswordEmailError = null;
  for (final otpController in otpControllers) {
    otpController.clear();
  }
  newPasswordController.clear();
  confirmNewPasswordController.clear();
  resetPasswordError = null;
  confirmResetPasswordError = null;
  hideResetPassword.value = true;
  hideConfirmResetPassword.value = true;
  isForgotPasswordLoading.value = false;
  isVerifyingOtp.value = false;
  isResettingPassword.value = false;
  isSendingResetEmail.value = false;
}

void clearLoginForm() {
  loginEmailController.clear();
  loginPasswordController.clear();
  loginEmailError = null;
  loginPasswordError = null;
  hideLoginPassword.value = true;
  isLoggingIn.value = false;
  FocusManager.instance.primaryFocus?.unfocus();
  update();
}

void clearSignupForm() {
  signupNameController.clear();
  signupEmailController.clear();
  signupPasswordController.clear();
  signupConfirmPasswordController.clear();
  signupNameError = null;
  signupEmailError = null;
  signupPasswordError = null;
  signupConfirmPasswordError = null;
  isSigningUp.value = false;
  FocusManager.instance.primaryFocus?.unfocus();
  update();
}

Future<void> resetPassword() async {
  if (isResettingPassword.value) return;

  if (!_validateResetPasswordForm()) return;

  final email = forgotPasswordEmailController.text.trim();
  final password = newPasswordController.text.trim();
  final confirmPassword = confirmNewPasswordController.text.trim();

  isResettingPassword.value = true;

  try {
    final authResult = await _postAuth(
      '/user/resetPassword',
      body: {
        'email': email,
        'password': password,
        'confirmpassword': confirmPassword,
      },
    );

    if (authResult.ok) {
      clearForgotPasswordFlow();
      AppFeedback.showSuccess(
        'Password reset successful',
        onPrimaryTap: () {
          Get.back<void>();
          Get.offAllNamed(AppRoutes.onboardingLogin);
        },
      );
    }
  } finally {
    isResettingPassword.value = false;
  }
}

 Future<void> verifyOtp() async {
  if (isVerifyingOtp.value) return;

  final otp = enteredOtp.trim();

  if (otp.length != otpLength) {
    AppFeedback.showMessage(
      title: 'Invalid Code',
      message: 'Please enter the 6-digit code',
    );
    return;
  }

  isVerifyingOtp.value = true;

  try {
    final authResult = await _postAuth(
      '/user/verifyOtp',
      body: {
        'email': forgotPasswordEmailController.text.trim(),
        'otp': otp,
      },
    );

    if (authResult.ok) {
      Get.to(
        () => const ResetPasswordView(),
        transition: Transition.fadeIn,
        duration: const Duration(milliseconds: 300),
      );
    }
  } finally {
    isVerifyingOtp.value = false;
  }
}

Future<void> resendOtp() async {
  // resend logic
}

Future<void> forgotPassword() async {
  if (isForgotPasswordLoading.value) return;

  if (!_validateForgotPasswordForm()) return;

  final email = forgotPasswordEmailController.text.trim();

  isForgotPasswordLoading.value = true;
  try {
    final authResult = await _postAuth(
      '/user/forgotPassword',
      body: {'email': email},
      glassErrorDialog: true,
    );
    if (authResult.ok) {
      Get.to(
        () => const EmailVerificationView(),
        transition: Transition.fadeIn,
        duration: const Duration(milliseconds: 300),
      );
    }
  } finally {
    isForgotPasswordLoading.value = false;
  }
}

String get enteredOtp =>
    otpControllers.map((controller) => controller.text.trim()).join();

  final OnboardingContentModel content = const OnboardingContentModel(
    title: 'Arrive into calm',
    subtitle: 'Slow your breath. Let\nyour mind soften.',
    buttonText: 'Begin your reset',
    backgroundGradient: [
      Color(0xFF9FA2FF),
      Color(0xFFE9C6E9),
      Color(0xFFDAD0F1),
      Color(0xFFAA9EF3),
    ],
    buttonGradient: [Color(0xFF5A4EE4), Color(0xFFB582E5)],
  );

  @override
  void onInit() {
    super.onInit();
    breathingController = AnimationController(
      vsync: this,
      duration: kBreathingOrbCycleDuration,
    );

    if (!Get.testMode) {
      breathingController.repeat();
      // Prefetch goals early so onboarding screen 4 can show them immediately.
      ensureGoalsLoaded();
      final token = AuthStorage.instance.accessToken?.trim();
      if (token != null && token.isNotEmpty) {
        unawaited(_awaitScreen1UserPreference(token));
      }
    }
    _bindAuthFieldErrorClear(signupNameController, () {
      if (signupNameError == null) return false;
      signupNameError = null;
      return true;
    });
    _bindAuthFieldErrorClear(signupEmailController, () {
      if (signupEmailError == null) return false;
      signupEmailError = null;
      return true;
    });
    _bindAuthFieldErrorClear(signupPasswordController, () {
      if (signupPasswordError == null) return false;
      signupPasswordError = null;
      return true;
    });
    _bindAuthFieldErrorClear(signupConfirmPasswordController, () {
      if (signupConfirmPasswordError == null) return false;
      signupConfirmPasswordError = null;
      return true;
    });
    _bindAuthFieldErrorClear(loginEmailController, () {
      if (loginEmailError == null) return false;
      loginEmailError = null;
      return true;
    });
    _bindAuthFieldErrorClear(loginPasswordController, () {
      if (loginPasswordError == null) return false;
      loginPasswordError = null;
      return true;
    });
    _bindAuthFieldErrorClear(forgotPasswordEmailController, () {
      if (forgotPasswordEmailError == null) return false;
      forgotPasswordEmailError = null;
      return true;
    });
    _bindAuthFieldErrorClear(newPasswordController, () {
      if (resetPasswordError == null) return false;
      resetPasswordError = null;
      return true;
    });
    _bindAuthFieldErrorClear(confirmNewPasswordController, () {
      if (confirmResetPasswordError == null) return false;
      confirmResetPasswordError = null;
      return true;
    });
  }

  void _bindAuthFieldErrorClear(
    TextEditingController controller,
    bool Function() clearErrorIfNeeded,
  ) {
    controller.addListener(() {
      if (clearErrorIfNeeded()) update();
    });
  }

  bool _validateForgotPasswordForm() {
    forgotPasswordEmailError =
        InputValidators.emailError(forgotPasswordEmailController.text);
    update();
    return forgotPasswordEmailError == null;
  }

  bool _validateResetPasswordForm() {
    final password = newPasswordController.text.trim();
    final confirm = confirmNewPasswordController.text.trim();
    resetPasswordError = InputValidators.passwordError(password);
    confirmResetPasswordError =
        InputValidators.confirmPasswordError(password, confirm);
    update();
    return resetPasswordError == null && confirmResetPasswordError == null;
  }

  bool _validateSignupForm() {
    final password = signupPasswordController.text.trim();
    final confirm = signupConfirmPasswordController.text.trim();
    signupNameError = InputValidators.nameError(
      signupNameController.text,
      maxLength: InputValidators.editProfileNameMaxLength,
    );
    signupEmailError = InputValidators.emailError(signupEmailController.text);
    signupPasswordError = InputValidators.passwordError(password);
    signupConfirmPasswordError =
        InputValidators.confirmPasswordError(password, confirm);
    update();
    return signupNameError == null &&
        signupEmailError == null &&
        signupPasswordError == null &&
        signupConfirmPasswordError == null;
  }

  bool _validateLoginForm() {
    loginEmailError = InputValidators.emailError(loginEmailController.text);
    loginPasswordError = InputValidators.loginPasswordError(
      loginPasswordController.text,
    );
    update();
    return loginEmailError == null && loginPasswordError == null;
  }

  @override
  void onClose() {
    breathingController.dispose();
    signupNameController.dispose();
    signupEmailController.dispose();
    signupPasswordController.dispose();
    signupConfirmPasswordController.dispose();
    loginEmailController.dispose();
    loginPasswordController.dispose();
    super.onClose();
  }

  void goToOnboardingScreen2() {
    Get.toNamed(AppRoutes.onboardingScreen2);
  }


Future<void> sendPasswordReset() async {
  if (isSendingResetEmail.value) return;
  isSendingResetEmail.value = true;
  try {
    final ok = await forgotPassword();
  } finally {
    isSendingResetEmail.value = false;
  }
}

void goToForgetPasswordView() {
  Get.to(
    () => const ForgetPasswordView(),
    transition: Transition.fadeIn,
    duration: const Duration(milliseconds: 300),
  );
}

  /// Logged-in users skip the login / sign-up hub (screen 2) and calm bridge (screen 3).
  Future<void> goToNextFromOnboardingScreen1() async {
    if (_beginResetNavigationLocked) return;
    _beginResetNavigationLocked = true;
    try {
      final t = AuthStorage.instance.accessToken?.trim();
      if (t == null || t.isEmpty) {
        goToOnboardingScreen2();
        return;
      }

      isBeginResetLoading.value = true;
      try {
        await _routeLoggedInUserFromScreen1(t);
      } finally {
        isBeginResetLoading.value = false;
      }
    } finally {
      _beginResetNavigationLocked = false;
    }
  }

  /// After login/signup: calm bridge (screen 3) for signup; login goes straight home.
  /// Login skips remaining onboarding; signup continues through 4–5.
  Future<void> navigateAfterSuccessfulAuth({
    bool skipRemainingOnboardingAfterScreen3 = true,
  }) async {
    _ensureOnboardingController();
    clearLoginForm();
    clearSignupForm();

    final token = AuthStorage.instance.accessToken?.trim();
    if (token == null || token.isEmpty) {
      _skipOnboardingAfterScreen3 = false;
      Get.offAllNamed(AppRoutes.onboardingScreen3);
      return;
    }

    await _refreshProfileAfterAuth();
    await _loadUserPreferenceFromApi(token);
    _screen6PromptShowing = false;
    _skipOnboardingAfterScreen3 = skipRemainingOnboardingAfterScreen3;
    _fullOnboardingAfterAuth = !skipRemainingOnboardingAfterScreen3;
    if (_fullOnboardingAfterAuth) {
      _apiSavedChoiceId = null;
      userPreferenceRecordId.value = null;
      await UserPreferenceStorage.clear();
      await AuthStorage.instance.setOnboardingScreen6ShownOnce(false);
    }

    if (skipRemainingOnboardingAfterScreen3) {
      _enterAppDirectlyAfterLogin();
      return;
    }

    Get.offAllNamed(AppRoutes.onboardingScreen3);
  }

  void _ensureOnboardingController() {
    if (!Get.isRegistered<OnboardingController>()) {
      Get.put(OnboardingController(), permanent: true);
    }
  }

  _Screen1PostAuthAction _resolvePostAuthDestination(bool hasPreference) {
    if (!hasPreference) {
      return _Screen1PostAuthAction.goToScreen4;
    }
    if (AuthStorage.instance.isSubscribed) {
      return _Screen1PostAuthAction.goToHome;
    }
    if (AuthStorage.instance.trialRemainingDays > 0) {
      return _Screen1PostAuthAction.goToHome;
    }
    if (AuthStorage.instance.trialRemainingDays <= 0) {
      return _Screen1PostAuthAction.goToHome;
    }
    return _Screen1PostAuthAction.goToHome;
  }

  Future<void> _routeLoggedInUserFromScreen1(String token) async {
    final hasPreference = await _awaitScreen1UserPreference(token);
    await _executeScreen1PostAuthAction(
      _resolvePostAuthDestination(hasPreference),
    );
  }

  Future<void> _executeScreen1PostAuthAction(
    _Screen1PostAuthAction action, {
    bool replaceStack = false,
  }) async {
    switch (action) {
      case _Screen1PostAuthAction.goToHome:
        _enterAppDirectlyAfterLogin();
      case _Screen1PostAuthAction.goToScreen4:
        if (replaceStack) {
          Get.offAllNamed(AppRoutes.onboardingScreen4);
        } else {
          Get.toNamed(AppRoutes.onboardingScreen4);
        }
    }
  }

  Future<void> _refreshProfileAfterAuth() async {
    if (Get.isRegistered<ProfileController>()) {
      await Get.find<ProfileController>().refreshUser(forceRefresh: true);
      return;
    }
    await Get.put(ProfileController(), permanent: true)
        .refreshUser(forceRefresh: true);
  }

  void onScreen6Opened() {
    if (!shouldShowSubscriptionPopupOnScreen6) return;
    showScreen6SubscriptionPrompt();
  }

  void onScreen6ContinuePressed() {
    if (!shouldShowSubscriptionPopupOnScreen6) {
      completeOnboardingAndEnterApp();
      return;
    }
    showScreen6SubscriptionPrompt();
  }

  /// Subscription pitch on screen 6 — only when the user taps Continue Your Calm.
  bool get shouldShowSubscriptionPopupOnScreen6 {
    if (_fullOnboardingAfterAuth) return false;
    if (AuthStorage.instance.isSubscribed) return false;
    return AuthStorage.instance.isSubscriptionRestricted;
  }

  void showScreen6SubscriptionPrompt() {
    if (_screen6PromptShowing) return;
    _screen6PromptShowing = true;
    final isNight = currentVisualTheme == OnboardingVisualTheme.night;
    final kind = _fullOnboardingAfterAuth ||
            !AuthStorage.instance.isSubscriptionRestricted
        ? FreeTrialReminderKind.subscribePrompt
        : FreeTrialReminderKind.trialExpired;
    showFreeTrialReminderDialog(
      isNight: isNight,
      kind: kind,
      onContinue: () {
        _screen6PromptShowing = false;
        completeOnboardingAndEnterApp();
      },
      onSubscribe: () {
        _screen6PromptShowing = false;
        goToSubscriptionPlans();
      },
    );
  }

  /// One shared in-flight request for screen 1 so prefetch + tap reuse the same work.
  Future<bool> _awaitScreen1UserPreference(String token) {
    if (_screen1UserPreferenceInFlight != null) {
      return _screen1UserPreferenceInFlight!;
    }
    final future = _loadUserPreferenceFromApi(token);
    _screen1UserPreferenceInFlight = future;
    future.whenComplete(() {
      _screen1UserPreferenceInFlight = null;
    });
    return future;
  }

  void onLoginPressed() {
    Get.toNamed(AppRoutes.onboardingLogin);
  }

  void onSignUpPressed() {
    Get.toNamed(AppRoutes.onboardingSignup);
  }

  void onSkipForNowPressed() {
    FreemiumPaywallService.suppressNextAppOpenPaywall();
    Get.offAllNamed(AppRoutes.home);
    _scheduleDisposeAfterLeavingOnboarding(
      delay: const Duration(milliseconds: 450),
    );
  }

  void goToOnboardingScreen3() {
    _ensureOnboardingController();
    Get.toNamed(AppRoutes.onboardingScreen3);
  }

  /// Screen 3 CTA: after login → home; guest onboarding → preferences (screen 4).
  void goToNextFromOnboardingScreen3() {
    if (_skipOnboardingAfterScreen3) {
      _skipOnboardingAfterScreen3 = false;
      _enterAppDirectlyAfterLogin();
      return;
    }
    unawaited(goToOnboardingScreen4());
  }

  Future<void> goToOnboardingScreen4() async {
    if (!_fullOnboardingAfterAuth) {
      final t = AuthStorage.instance.accessToken?.trim();
      if (t != null && t.isNotEmpty) {
        final hasPreference = await _loadUserPreferenceFromApi(t);
        if (hasPreference) {
          goToOnboardingScreen5();
          return;
        }
      }
    }
    Get.toNamed(AppRoutes.onboardingScreen4);
  }

  void goToOnboardingScreen5() {
    Get.toNamed(AppRoutes.onboardingScreen5);
  }

 Future<void> savePreferencesAndGoToScreen5() async {
  if (isSavingPreferences.value) return;

  final choiceId = selectedGoalId.value?.trim() ?? '';
  if (choiceId.isEmpty) {
    _showError('Please select a preference first.');
    return;
  }

  final token = AuthStorage.instance.accessToken?.trim();
  if (token == null || token.isEmpty) {
    await UserPreferenceStorage.save(
      choiceId: choiceId,
      need: selectedNeed.value,
    );
    goToOnboardingScreen5();
    return;
  }

  isSavingPreferences.value = true;

  try {
    if (_apiSavedChoiceId == null ||
        userPreferenceRecordId.value?.trim().isEmpty != false) {
      await _loadUserPreferenceFromApi(token);
    }

    if (_apiSavedChoiceId == choiceId &&
        (userPreferenceRecordId.value?.trim().isNotEmpty ?? false)) {
      await UserPreferenceStorage.save(
        choiceId: choiceId,
        need: selectedNeed.value,
      );
      goToOnboardingScreen5();
      return;
    }

    bool ok;
    final preferenceId = userPreferenceRecordId.value?.trim() ?? '';

    if (preferenceId.isNotEmpty) {
      if (kDebugMode) {
        debugPrint(
          '[Preferences] Existing preference found. Updating: $preferenceId',
        );
      }
      ok = await _updateUserPreference(
        token: token,
        preferenceId: preferenceId,
        onboardingChoiceId: choiceId,
      );
    } else {
      if (kDebugMode) {
        debugPrint('[Preferences] No existing preference found. Creating.');
      }
      ok = await _postUserPreferences(
        token: token,
        onboardingChoiceId: choiceId,
      );
    }

    if (ok) {
      _apiSavedChoiceId = choiceId;
      await UserPreferenceStorage.save(
        choiceId: choiceId,
        need: selectedNeed.value,
      );
      goToOnboardingScreen5();
    }
  } finally {
    isSavingPreferences.value = false;
  }
}

  Future<bool> _hasCompletedSevenNights(String token) async {
    var journeyId = AppRoutes.guidedJourneyId;
    try {
      final journeys = await HomeJourneysService.instance.fetchJourneys();
      if (journeys.isNotEmpty && journeys.first.id.trim().isNotEmpty) {
        journeyId = journeys.first.id.trim();
      }
    } catch (_) {}

    try {
      final result = await JourneyProgressService.instance.startJourney(
        token: token,
        journeyId: journeyId,
      );
      return result.isCompletedFlagFromApi;
    } catch (_) {
      return false;
    }
  }

  Future<void> preparePreferencesForProfileEdit() async {
    if (_profilePreferencesLoadInFlight) return;
    _profilePreferencesLoadInFlight = true;
    profilePreferencesHydrating.value = true;
    selectedGoalId.value = null;
    try {
      await refreshGoals(
        autoSelectFirstWhenLoggedIn: false,
        restoreLocalSelection: true,
      );
      final token = AuthStorage.instance.accessToken?.trim();
      if (token != null && token.isNotEmpty) {
        final loaded = await _loadUserPreferenceFromApi(token);
        if (!loaded) {
          _applyLocalPreferenceFromStorage();
        }
      } else {
        _applyLocalPreferenceFromStorage();
      }
    } finally {
      profilePreferencesHydrating.value = false;
      _profilePreferencesLoadInFlight = false;
    }
  }

  Future<void> updateUserPreferenceAndClose() async {
    if (isSavingPreferences.value) return;
    final choiceId = selectedGoalId.value?.trim() ?? '';
    if (choiceId.isEmpty) {
      _showError('Please select a preference first.');
      return;
    }

    final token = AuthStorage.instance.accessToken?.trim();
    if (token == null || token.isEmpty) {
      await UserPreferenceStorage.save(
        choiceId: choiceId,
        need: selectedNeed.value,
      );
      Get.back<void>();
      Get.back<void>();
      return;
    }

    if (_apiSavedChoiceId == null ||
        userPreferenceRecordId.value?.trim().isEmpty != false) {
      await _loadUserPreferenceFromApi(token);
    }

    if (_apiSavedChoiceId == choiceId &&
        (userPreferenceRecordId.value?.trim().isNotEmpty ?? false)) {
      await UserPreferenceStorage.save(
        choiceId: choiceId,
        need: selectedNeed.value,
      );
      Get.back<void>();
      Get.back<void>();
      return;
    }

    isSavingPreferences.value = true;
    try {
      final recordId = userPreferenceRecordId.value?.trim() ?? '';
      final ok = recordId.isNotEmpty
          ? await _updateUserPreference(
              token: token,
              preferenceId: recordId,
              onboardingChoiceId: choiceId,
            )
          : await _postUserPreferences(
              token: token,
              onboardingChoiceId: choiceId,
            );
      if (ok) {
        _apiSavedChoiceId = choiceId;
        await UserPreferenceStorage.save(
          choiceId: choiceId,
          need: selectedNeed.value,
        );
        GlassActionDialog.show(
          title: 'Preferences',
          message: 'Your preference is updated successfully.',
          primaryText: 'OK',
          onPrimaryTap: () {
            Get.back<void>();
            Get.back<void>();
          },
        );
      }
    } finally {
      isSavingPreferences.value = false;
    }
  }

  Future<void> goToOnboardingScreen6() async {
    if (_fullOnboardingAfterAuth) {
      await AuthStorage.instance.setOnboardingScreen6ShownOnce(true);
      completeOnboardingAndEnterAppWithFade();
      return;
    }

    // Always allow one initial display.
    if (!AuthStorage.instance.hasShownOnboardingScreen6Once) {
      await AuthStorage.instance.setOnboardingScreen6ShownOnce(true);
      Get.toNamed(AppRoutes.onboardingScreen6);
      return;
    }

    // After first time: only logged-in users with 7-day completion.
    final token = AuthStorage.instance.accessToken?.trim();
    if (token != null && token.isNotEmpty) {
      final completed = await _hasCompletedSevenNights(token);
      if (completed) {
        Get.toNamed(AppRoutes.onboardingScreen6);
        return;
      }
    }

    completeOnboardingAndEnterApp();
  }

  /// Main app tab after onboarding, matching former subscription screen routing.
  AppBottomTab get targetTabAfterOnboarding {
    final isNight = currentVisualTheme == OnboardingVisualTheme.night;
    return switch (selectedNeed.value) {
      OnboardingNeed.sleepDeeplyTonight => AppBottomTab.sleep,
      OnboardingNeed.feelCalmAndSteady => AppBottomTab.calm,
      OnboardingNeed.clearMyMind =>
        isNight ? AppBottomTab.sleep : AppBottomTab.calm,
    };
  }

  void completeOnboardingAndEnterApp() {
    _fullOnboardingAfterAuth = false;
    FreemiumPaywallService.suppressNextAppOpenPaywall();
    Get.offAll(() => TabsRootView(initialTab: targetTabAfterOnboarding));
    _scheduleDisposeAfterLeavingOnboarding();
  }

  /// Used when finishing from screen 5 (sleep path) for a softer handoff.
  void completeOnboardingAndEnterAppWithFade() {
    _fullOnboardingAfterAuth = false;
    FreemiumPaywallService.suppressNextAppOpenPaywall();
    Get.offAll(
      () => TabsRootView(initialTab: targetTabAfterOnboarding),
      transition: Transition.fadeIn,
      duration: const Duration(milliseconds: 420),
    );
    _scheduleDisposeAfterLeavingOnboarding(
      delay: const Duration(milliseconds: 450),
    );
  }

  /// Logged-in users skip onboarding screen 6 and subscription pitch.
  void _enterAppDirectlyAfterLogin() {
    _fullOnboardingAfterAuth = false;
    _skipOnboardingAfterScreen3 = false;
    _screen6PromptShowing = false;
    FreemiumPaywallService.suppressNextAppOpenPaywall();
    Get.offAllNamed(AppRoutes.home);
    _scheduleDisposeAfterLeavingOnboarding(
      delay: const Duration(milliseconds: 450),
    );
  }

  /// Wait until onboarding routes are gone before deleting the controller.
  /// A microtask was too early and crashed [OnboardingScreen1View]'s Obx rebuild.
  void _scheduleDisposeAfterLeavingOnboarding({
    Duration delay = Duration.zero,
  }) {
    void runDispose() {
      if (!Get.isRegistered<OnboardingController>()) return;
      final route = Get.currentRoute;
      if (route.startsWith('/onboarding')) return;
      disposeRegistered();
    }

    if (delay > Duration.zero) {
      Future<void>.delayed(delay, runDispose);
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        runDispose();
      });
    });
  }

  void goToSubscriptionPlans() {
    Get.toNamed(AppRoutes.subscriptionPlans);
  }

  void onContinueToDriftPressed() {
    handleOnboardingScreen5PrimaryCta();
  }

  void onSaveMySpacePressed() {
    final t = AuthStorage.instance.accessToken?.trim();
    if (t == null || t.isEmpty) {
      _showLoginSignupPopup();
      return;
    }
    handleOnboardingScreen5PrimaryCta();
  }

  Future<void> handleOnboardingScreen5PrimaryCta() async {
    if (_fullOnboardingAfterAuth) {
      await AuthStorage.instance.setOnboardingScreen6ShownOnce(true);
      completeOnboardingAndEnterAppWithFade();
      return;
    }

    // First time -> show Screen 6
    if (!AuthStorage.instance.hasShownOnboardingScreen6Once) {
      await AuthStorage.instance.setOnboardingScreen6ShownOnce(true);
      Get.toNamed(AppRoutes.onboardingScreen6);
      return;
    }

    final token = AuthStorage.instance.accessToken?.trim();

    // Logged-in users
    if (token != null && token.isNotEmpty) {
      final completed = await _hasCompletedSevenNights(token);

      if (completed) {
        Get.toNamed(AppRoutes.onboardingScreen6);
      } else {
        completeOnboardingAndEnterAppWithFade();
      }
      return;
    }

    // Not logged in -> go directly to selected tab
    completeOnboardingAndEnterAppWithFade();
  }

  void goToLoginFromRecovery() {
    Get.toNamed(AppRoutes.onboardingLogin);
  }

  void selectNeed(OnboardingNeed need) {
    selectedNeed.value = need;
  }

  /// Call once when onboarding screen 4 is shown (avoids refetch on every rebuild).
  Future<void> ensureGoalsLoaded() async {
    if (_goalsFetchRequested) return;
    _goalsFetchRequested = true;
    await refreshGoals();
  }

  /// Reload goals from API (e.g. retry after error).
  ///
  /// [restoreLocalSelection] – when `true` and the user is a guest, the
  /// previously saved local preference is restored (used by the profile-edit
  /// flow).  Defaults to `false` so that the initial onboarding prefetch and
  /// the guest flow never auto-select a stale choice (fixes the bug where
  /// "Skip Now" on the login screen left a goal pre-selected on screen 4).
  Future<void> refreshGoals({
    bool forceRefresh = false,
    bool autoSelectFirstWhenLoggedIn = true,
    bool restoreLocalSelection = false,
  }) async {
    final isLoggedIn =
        (AuthStorage.instance.accessToken?.trim().isNotEmpty ?? false);

    if (!isLoggedIn) {
      selectedGoalId.value = null;
      // Wipe any stale on-disk preference so it cannot be restored by any
      // code path during fresh guest onboarding.  The profile-edit flow
      // passes restoreLocalSelection:true and skips this block.
      if (!restoreLocalSelection) {
        unawaited(UserPreferenceStorage.clear());
      }
    }

    goalsLoading.value = true;
    goalsError.value = null;

    try {
      final list = await OnboardingGoalsService.instance.fetchGoals(
        forceRefresh: forceRefresh,
      );

      goals.assignAll(list);

      if (goals.isEmpty) {
        selectedGoalId.value = null;
        goalsError.value = 'No goals available.';
        return;
      }

      if (isLoggedIn) {
        final currentId = selectedGoalId.value;
        final stillValid =
            currentId != null && goals.any((g) => g.id == currentId);

        if (autoSelectFirstWhenLoggedIn && !stillValid) {
          selectGoal(goals.first);
        }
        return;
      }

      // Only restore the previously saved local preference when explicitly
      // requested (e.g. the profile-edit flow).  During fresh onboarding the
      // guest should start with no option pre-selected.
      if (restoreLocalSelection) {
        _applyLocalPreferenceFromStorage();
      }
    } catch (e) {
      goals.clear();
      selectedGoalId.value = null;
      goalsError.value = e.toString();
    } finally {
      goalsLoading.value = false;
    }
  }

  void _applyLocalPreferenceFromStorage() {
    if (goals.isEmpty) return;

    final localId = UserPreferenceStorage.readChoiceId();
    if (localId != null) {
      for (final goal in goals) {
        if (goal.id.trim() == localId) {
          selectGoal(goal);
          return;
        }
      }
    }

    final localNeed = UserPreferenceStorage.readNeed();
    if (localNeed != null) {
      for (final goal in goals) {
        if (goal.toOnboardingNeed() == localNeed) {
          selectGoal(goal);
          return;
        }
      }
      selectedNeed.value = localNeed;
    }
  }

  void selectGoal(GoalModel goal) {
    selectedGoalId.value = goal.id;
    print("selected goal $selectedGoalId");
    selectedNeed.value = goal.toOnboardingNeed();
  }

  bool isGoalSelected(GoalModel goal) {
    if (profilePreferencesHydrating.value) return false;
    return selectedGoalId.value?.trim() == goal.id.trim();
  }

  OnboardingVisualTheme get currentVisualTheme {
    switch (selectedNeed.value) {
      case OnboardingNeed.sleepDeeplyTonight:
        return OnboardingVisualTheme.night;
      case OnboardingNeed.feelCalmAndSteady:
        return OnboardingVisualTheme.day;
      case OnboardingNeed.clearMyMind:
        final now = DateTime.now();
        final isNight = now.hour >= 18 || now.hour < 6;
        return isNight ? OnboardingVisualTheme.night : OnboardingVisualTheme.day;
    }
  }

  Future<void> signUp() async {
    if (isSigningUp.value) return;
    if (!_validateSignupForm()) return;

    final name = InputValidators.sanitizeName(signupNameController.text);
    final email = signupEmailController.text.trim();
    final password = signupPasswordController.text.trim();

    isSigningUp.value = true;
    try {
      final authResult = await _postAuth(
        '/user/signup',
        body: {'name': name, 'email': email, 'password': password},
      );
      if (authResult.ok) {
        await PushNotificationService.instance.regenerateAndSyncToken();
        await navigateAfterSuccessfulAuth(
          skipRemainingOnboardingAfterScreen3: false,
        );
      } else {
        _applySignupApiFieldErrors(authResult.responseBody);
      }
    } finally {
      isSigningUp.value = false;
    }
  }

  Future<void> logInWithGoogle() async {
    if (isGoogleLoggingIn.value || isLoggingIn.value) return;
    isGoogleLoggingIn.value = true;
    try {
      final googlePayload = await GoogleAuthService.instance
          .signInForBackend()
          .timeout(const Duration(seconds: 30));
      if (kDebugMode) {
        debugPrint(
          '[GoogleLogin] backend payload ready '
          'email=${googlePayload.email} name=${googlePayload.displayName}',
        );
      }
      if (kDebugMode) {
        final trimmed = googlePayload.idToken;
        debugPrint('[GoogleLogin] idToken length=${trimmed.length}');
      }
      if (kDebugMode) {
        debugPrint('[GoogleLogin] calling backend POST $_baseUrl/user/google-login');
      }
      final authResult = await _postAuth(
        '/user/google-login',
        body: {
          'idToken': googlePayload.idToken,
          'name': googlePayload.displayName ?? '',
          'email': googlePayload.email,
        },
      );
      if (authResult.ok) {
        await PushNotificationService.instance.regenerateAndSyncToken();
        final useFullOnboarding = await _shouldUseFullOnboardingAfterGoogleAuth(
          authResponseBody: authResult.responseBody,
        );
        await navigateAfterSuccessfulAuth(
          skipRemainingOnboardingAfterScreen3: !useFullOnboarding,
        );
      } else if (kDebugMode) {
        debugPrint('[GoogleLogin] Backend /user/google-login returned failure.');
      }
    } on TimeoutException {
      _showError('Google sign-in timed out. Please try again.');
    } on GoogleSignInUserCancelled catch (e) {
      if (kDebugMode) {
        debugPrint(
          '[GoogleLogin] User cancelled Google account picker. '
          'description=${e.description}',
        );
      }
      if (e.isAccountReauthFailed) {
        _showError(
          'Google account re-auth failed on this device. '
          'Please remove and re-add your Google account, then try again.',
        );
      }
    } on GoogleSignInException catch (e) {
      if (kDebugMode) {
        debugPrint(
          '[GoogleLogin] GoogleSignInException code=${e.code} '
          'description=${e.description} details=${e.details}',
        );
      }
      _showError(e.description ?? 'Google sign-in failed.');
    } on FirebaseAuthException catch (e) {
      if (kDebugMode) {
        debugPrint(
          '[GoogleLogin] FirebaseAuthException code=${e.code} '
          'message=${e.message}',
        );
      }
      _showError(e.message?.trim().isNotEmpty == true ? e.message! : 'Google sign-in failed.');
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[GoogleLogin] Unexpected error: $e');
        debugPrint('$st');
      }
      _showError('Google sign-in failed. Please try again.');
    } finally {
      isGoogleLoggingIn.value = false;
    }
  }

  Future<void> logIn() async {
    if (isLoggingIn.value) return;
    if (!_validateLoginForm()) return;

    final email = loginEmailController.text.trim();
    final password = loginPasswordController.text.trim();

    isLoggingIn.value = true;
    try {
      final authResult = await _postAuth(
        '/user/login',
        body: {'email': email, 'password': password},
      );
      if (authResult.ok) {
        await PushNotificationService.instance.regenerateAndSyncToken();
        await navigateAfterSuccessfulAuth();
      }
    } finally {
      isLoggingIn.value = false;
    }
  }

Future<void> signInWithApple() async {
  if (isAppleSigningIn.value) return;

  try {
    isAppleSigningIn.value = true;

    final rawNonce = _generateNonce();
    final nonce = _sha256ofString(rawNonce);

    final appleCredential =
        await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
      nonce: nonce,
    );

    final oauthCredential =
        OAuthProvider("apple.com").credential(
      idToken: appleCredential.identityToken,
      rawNonce: rawNonce,
    );

    final userCredential = await FirebaseAuth.instance
        .signInWithCredential(oauthCredential);

    final user = userCredential.user;

    debugPrint('Apple Login Success: ${user?.uid}');
    debugPrint('Email: ${user?.email}');

    AppFeedback.showSuccess('Signed in with Apple successfully.');
  } on FirebaseAuthException catch (e) {
    AppFeedback.showMessage(
      title: 'Apple Sign In',
      message: e.message ?? 'Authentication failed.',
    );
  } catch (e) {
    debugPrint('Apple Sign In Error: $e');

    AppFeedback.showMessage(
      title: 'Apple Sign In',
      message: 'Something went wrong.',
    );
  } finally {
    isAppleSigningIn.value = false;
  }
}

String _generateNonce([int length = 32]) {
  const charset =
      '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';

  final random = Random.secure();

  return List.generate(
    length,
    (_) => charset[random.nextInt(charset.length)],
  ).join();
}

String _sha256ofString(String input) {
  final bytes = utf8.encode(input);
  final digest = sha256.convert(bytes);
  return digest.toString();
}

  Future<bool> _shouldUseFullOnboardingAfterGoogleAuth({
    required String authResponseBody,
  }) async {
    if (Get.currentRoute == AppRoutes.onboardingSignup) {
      return true;
    }

    final isNewFromApi = _isNewUserFromAuthBody(authResponseBody);
    if (isNewFromApi == true) {
      return true;
    }

    final token = AuthStorage.instance.accessToken?.trim();
    if (token == null || token.isEmpty) {
      return true;
    }

    final hasPreference = await _loadUserPreferenceFromApi(token);
    if (!hasPreference) {
      return true;
    }

    if (isNewFromApi == false) {
      return false;
    }

    return false;
  }

  Future<_AuthPostResult> _postAuth(
    String path, {
    required Map<String, dynamic> body,
    bool glassErrorDialog = false,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    try {
      if (kDebugMode) {
        debugPrint(
          '[AuthApi] POST $uri '
          'body=${jsonEncode(body)} '
        );
      }
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 20));
      if (kDebugMode) {
        final rawBody = response.body;
        final preview =
            rawBody.length > 300 ? '${rawBody.substring(0, 300)}...' : rawBody;
        debugPrint(
          '[AuthApi] RESPONSE status=${response.statusCode} body=$preview',
        );
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final failureMessage = _authFailureMessage(response.body);
        if (failureMessage != null) {
          if (glassErrorDialog) {
            _showGlassError(title: 'Error', message: failureMessage);
          } else {
            _showError(failureMessage);
          }
          return _AuthPostResult(ok: false, responseBody: response.body);
        }
        if (path.contains('login') ||
            path.contains('signup') ||
            path.contains('google')) {
          await _persistAuthTokenFromBody(response.body);
        }
        return _AuthPostResult(ok: true, responseBody: response.body);
      }

      final message = _extractAuthErrorMessage(response.body) ??
          'Request failed (${response.statusCode}).';
      if (glassErrorDialog) {
        _showGlassError(title: 'Error', message: message);
      } else {
        _showError(message);
      }
      return _AuthPostResult(ok: false, responseBody: response.body);
    } on TimeoutException {
      if (kDebugMode) {
        debugPrint('[AuthApi] TIMEOUT POST $uri');
      }
      const msg = 'Request timed out. Please try again.';
      if (glassErrorDialog) {
        _showGlassError(title: 'Error', message: msg);
      } else {
        _showError(msg);
      }
      return const _AuthPostResult(ok: false);
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[AuthApi] ERROR POST $uri: $e');
        debugPrint('$st');
      }
      const msg = 'Network error. Please try again.';
      if (glassErrorDialog) {
        _showGlassError(title: 'Error', message: msg);
      } else {
        _showError(msg);
      }
      return const _AuthPostResult(ok: false);
    }
  }

  Future<bool> _postUserPreferences({
    required String token,
    required String onboardingChoiceId,
  }) async {
    final uri = Uri.parse('$_baseUrl/user/addUserPreferences');
    final body = jsonEncode({'onboarding_choice': onboardingChoiceId});
    try {
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: body,
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        // If API returns explicit failure, surface it.
        final trimmed = response.body.trim();
        if (trimmed.isNotEmpty) {
          try {
            final decoded = jsonDecode(trimmed);
            if (decoded is Map &&
                (decoded['success'] == false || decoded['status'] == false)) {
              final msg = decoded['message']?.toString() ??
                  'Could not save preferences.';
              _showError(msg);
              return false;
            }
          } catch (_) {}
        }
        return true;
      }

      final msg = _extractMessage(response.body) ??
          'Request failed (${response.statusCode}).';
      _showError(msg);
      return false;
    } catch (_) {
      _showError('Network error. Please try again.');
      return false;
    }
  }

  Future<bool> _updateUserPreference({
    required String token,
    required String preferenceId,
    required String onboardingChoiceId,
  }) async {
    final id = preferenceId.trim();
    final uri = Uri.parse('$_baseUrl/user/updateUserPreference/$id');
    final body = jsonEncode({'onboarding_choice': onboardingChoiceId});
    try {
      final response = await http.patch(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: body,
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final trimmed = response.body.trim();
        if (trimmed.isNotEmpty) {
          try {
            final decoded = jsonDecode(trimmed);
            if (decoded is Map &&
                (decoded['success'] == false || decoded['status'] == false)) {
              final msg = decoded['message']?.toString() ??
                  'Could not update preferences.';
              _showError(msg);
              return false;
            }
          } catch (_) {}
        }
        return true;
      }
      final msg = _extractMessage(response.body) ??
          'Request failed (${response.statusCode}).';
      _showError(msg);
      return false;
    } catch (_) {
      _showError('Network error. Please try again.');
      return false;
    }
  }

  Future<bool> _loadUserPreferenceFromApi(String token) async {
    print("load api called");
    final uri = Uri.parse('$_baseUrl/user/getUserPreference');
    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        _apiSavedChoiceId = null;
        selectedGoalId.value = null;
        return false;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return false;
      if (decoded['status'] == false || decoded['success'] == false) {
        _apiSavedChoiceId = null;
        return false;
      }

      final data = decoded['data'];
      if (data is! Map<String, dynamic>) {
        _apiSavedChoiceId = null;
        return false;
      }
      userPreferenceRecordId.value = data['_id']?.toString().trim();
      final choice = data['onboarding_choice'];

      String? choiceId;
      String? choiceTitle;
      if (choice is Map<String, dynamic>) {
        choiceId = choice['_id']?.toString().trim();
        choiceTitle = choice['title']?.toString().trim();
      } else if (choice != null) {
        choiceId = choice.toString().trim();
      }

      if (choiceId == null || choiceId.isEmpty) {
        _apiSavedChoiceId = null;
        return false;
      }
      selectedGoalId.value = choiceId;
      _apiSavedChoiceId = choiceId;

      if (choiceTitle != null && choiceTitle.isNotEmpty) {
        final title = choiceTitle.toLowerCase();
        if (title.contains('sleep')) {
          selectedNeed.value = OnboardingNeed.sleepDeeplyTonight;
        } else if (title.contains('calm') || title.contains('steady')) {
          selectedNeed.value = OnboardingNeed.feelCalmAndSteady;
        } else if (title.contains('clear')) {
          selectedNeed.value = OnboardingNeed.clearMyMind;
        }
      }

      await UserPreferenceStorage.save(
        choiceId: choiceId,
        need: selectedNeed.value,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _persistAuthTokenFromBody(String body) async {
    final isSubscribed = _extractIsSubscribedFromBody(body);
    if (isSubscribed != null) {
      await AuthStorage.instance.setIsSubscribed(isSubscribed);
    }
    final trial = _extractTrialInfoFromBody(body);
    if (trial != null) {
      await AuthStorage.instance.setTrialInfo(
        isTrialActive: trial.isTrialActive,
        totalDays: trial.totalDays,
        usedDays: trial.usedDays,
        remainingDays: trial.remainingDays,
      );
    }
    final token = _extractTokenFromBody(body);
    if (token != null && token.isNotEmpty) {
      await AuthStorage.instance.setAccessToken(token);
      unawaited(PlaybackAccessService.instance.syncPlaybackStatus());
    }
  }

  String? _extractTokenFromBody(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        return _findTokenInMap(decoded);
      }
    } catch (_) {}
    return null;
  }

  bool? _extractIsSubscribedFromBody(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return null;
      final subscription = decoded['subscription'];
      if (subscription is Map<String, dynamic>) {
        final value = subscription['isSubscribed'];
        if (value is bool) return value;
      }
    } catch (_) {}
    return null;
  }

  _TrialInfo? _extractTrialInfoFromBody(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return null;
      final trial = decoded['trial'];
      if (trial is! Map<String, dynamic>) return null;
      return _TrialInfo(
        isTrialActive: trial['isTrialActive'] == true,
        totalDays: _toInt(trial['totalDays']),
        usedDays: _toInt(trial['usedDays']),
        remainingDays: _toInt(trial['remainingDays']),
      );
    } catch (_) {}
    return null;
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String? _findTokenInMap(Map<String, dynamic> map) {
    const keys = ['token', 'accessToken', 'access_token', 'jwt'];
    for (final k in keys) {
      final v = map[k];
      if (v is String && v.trim().isNotEmpty) {
        return v.trim();
      }
    }
    final data = map['data'];
    if (data is Map) {
      return _findTokenInMap(Map<String, dynamic>.from(data));
    }
    return null;
  }

  String? _extractMessage(String body) => _extractAuthErrorMessage(body);

  /// Prefer `errors.name` / `errors.email`, then [error], then [message].
  String? _extractAuthErrorMessage(String body) {
    try {
      final data = jsonDecode(body);
      if (data is Map<String, dynamic>) {
        final fieldErrors = _extractNameEmailErrorsMessage(data);
        if (fieldErrors != null) return fieldErrors;

        final error = data['error'];
        if (error is String && error.trim().isNotEmpty) {
          return error.trim();
        }
        final message = data['message'];
        if (message is String && message.trim().isNotEmpty) {
          return message.trim();
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  String? _extractNameEmailErrorsMessage(Map<String, dynamic> data) {
    final errors = data['errors'];
    if (errors is! Map) return null;

    final parts = <String>[];
    for (final key in const ['name', 'email']) {
      final value = errors[key]?.toString().trim();
      if (value != null && value.isNotEmpty) {
        parts.add(value);
      }
    }
    if (parts.isEmpty) return null;
    return parts.join('\n');
  }

  void _applySignupApiFieldErrors(String body) {
    try {
      final data = jsonDecode(body);
      if (data is! Map<String, dynamic>) return;

      final errors = data['errors'];
      if (errors is! Map) return;

      var changed = false;
      final nameErr = errors['name']?.toString().trim();
      if (nameErr != null && nameErr.isNotEmpty) {
        signupNameError = nameErr;
        changed = true;
      }
      final emailErr = errors['email']?.toString().trim();
      if (emailErr != null && emailErr.isNotEmpty) {
        signupEmailError = emailErr;
        changed = true;
      }
      if (changed) update();
    } catch (_) {}
  }

  String? _authFailureMessage(String body) {
    try {
      final data = jsonDecode(body);
      if (data is Map &&
          (data['status'] == false || data['success'] == false)) {
        return _extractAuthErrorMessage(body) ??
            'Request failed. Please try again.';
      }
    } catch (_) {}
    return null;
  }

  bool? _isNewUserFromAuthBody(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map) return null;

      final maps = <Map<String, dynamic>>[
        Map<String, dynamic>.from(decoded),
      ];
      final data = decoded['data'];
      if (data is Map) {
        maps.add(Map<String, dynamic>.from(data));
      }
      final user = decoded['user'];
      if (user is Map) {
        maps.add(Map<String, dynamic>.from(user));
      }

      const newUserKeys = [
        'isNewUser',
        'newUser',
        'isNew',
        'isRegister',
        'isSignup',
        'isFirstLogin',
        'firstLogin',
        'registered',
        'isRegistered',
      ];
      const existingUserKeys = ['isExistingUser', 'existingUser'];

      for (final map in maps) {
        for (final key in newUserKeys) {
          final parsed = _parseTruthyAuthFlag(map[key]);
          if (parsed != null) return parsed;
        }
        for (final key in existingUserKeys) {
          final parsed = _parseTruthyAuthFlag(map[key]);
          if (parsed != null) return !parsed;
        }
      }

      final message = decoded['message']?.toString().trim().toLowerCase() ?? '';
      if (message.contains('register') ||
          message.contains('registered') ||
          message.contains('sign up') ||
          message.contains('signup') ||
          message.contains('account created') ||
          message.contains('welcome')) {
        return true;
      }
      if (message.contains('logged in') ||
          message.contains('login successful') ||
          message.contains('signed in')) {
        return false;
      }
    } catch (_) {}
    return null;
  }

  bool? _parseTruthyAuthFlag(dynamic value) {
    if (value == null) return null;
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true' ||
          normalized == 'yes' ||
          normalized == '1' ||
          normalized == 'new') {
        return true;
      }
      if (normalized == 'false' ||
          normalized == 'no' ||
          normalized == '0' ||
          normalized == 'existing') {
        return false;
      }
    }
    return null;
  }

  void _showGlassError({
    required String title,
    required String message,
  }) {
    GlassActionDialog.show(
      title: title,
      message: message,
      primaryText: 'OK',
      onPrimaryTap: () => Get.back<void>(),
    );
  }

  void _showError(String message) {
    AppFeedback.showError(message);
  }

  void _showLoginSignupPopup() {
    final isNight = currentVisualTheme == OnboardingVisualTheme.night;
    final titleColor = isNight
        ? const Color(0xFFE8DDF8)
        : const Color(0xFF41388C);
    final bodyColor = isNight
        ? const Color(0xFFD9C6F0)
        : const Color(0xFF574E9B);
    final glassTint = isNight
        ? const Color(0x6E241B48)
        : const Color(0x4DFFFFFF);
    final glassBorder = isNight
        ? Colors.white.withValues(alpha: 0.28)
        : const Color(0xCCFFFFFF);
    final glassShadow = isNight
        ? Colors.black.withValues(alpha: 0.45)
        : Colors.black.withValues(alpha: 0.22);
    final ctaGradient = isNight
        ? const LinearGradient(
            begin: Alignment.centerRight,
            end: Alignment.centerLeft,
            colors: [Color(0xFF9D5DD7), Color(0xFFA6A0CF)],
            stops: [0.1313, 0.9954],
          )
        : const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [Color(0xFF5A4EE4), Color(0xFFB582E5)],
          );

          GlassActionDialog.show(
  title:  'Sign in Required',
  message:
      'Please sign in to save your space.',
  primaryText: 'Sign In',
  secondaryText: 'Exit',
  onPrimaryTap: () {
    Get.back<void>();
     onSignUpPressed();
  },
  onSecondaryTap: () {
     Get.back<void>();
     Get.back<void>();
  },
);
  }
}

class _TrialInfo {
  const _TrialInfo({
    required this.isTrialActive,
    required this.totalDays,
    required this.usedDays,
    required this.remainingDays,
  });

  final bool isTrialActive;
  final int totalDays;
  final int usedDays;
  final int remainingDays;
}
