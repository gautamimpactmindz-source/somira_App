import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../widgets/glass_action_dialog.dart';

/// App-wide user messages shown as glass popups instead of snackbars.
abstract final class AppFeedback {
  static void dismissIfOpen() {
    if (Get.isSnackbarOpen) {
      Get.closeCurrentSnackbar();
    }
    if (Get.isDialogOpen == true) {
      Get.back<void>();
    }
  }

  static void showMessage({
    required String title,
    required String message,
    String primaryText = 'OK',
    VoidCallback? onPrimaryTap,
    bool barrierDismissible = true,
  }) {
    GlassActionDialog.show(
      title: title,
      message: message,
      primaryText: primaryText,
      barrierDismissible: barrierDismissible,
      onPrimaryTap: onPrimaryTap ?? () => Get.back<void>(),
    );
  }

  /// Glass popup without a button; auto-dismisses after [duration].
  static void showTransientMessage({
    required String title,
    required String message,
    Duration duration = const Duration(seconds: 3),
    bool barrierDismissible = false,
  }) {
    GlassActionDialog.showTransient(
      title: title,
      message: message,
      duration: duration,
      barrierDismissible: barrierDismissible,
    );
  }

  static void showError(
    String message, {
    String title = 'Error',
    VoidCallback? onPrimaryTap,
  }) {
    showMessage(
      title: title,
      message: message,
      onPrimaryTap: onPrimaryTap,
    );
  }

  static void showSuccess(
    String message, {
    String title = 'Success',
    VoidCallback? onPrimaryTap,
  }) {
    showMessage(
      title: title,
      message: message,
      onPrimaryTap: onPrimaryTap,
    );
  }
}
