import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../app.dart';
import '../../../shared/notifications/push_notification_service.dart';

/// When the user snoozes while the app is in the foreground, plays the alarm
/// locally after [snoozeDelay]. If the app goes to the background, the timer is
/// cancelled and the server push notification path handles playback instead.
class ForegroundSnoozeScheduler with WidgetsBindingObserver {
  ForegroundSnoozeScheduler._();
  static final ForegroundSnoozeScheduler instance = ForegroundSnoozeScheduler._();

  static const Duration snoozeDelay = Duration(minutes: 5);

  Timer? _timer;
  Map<String, dynamic>? _pendingArgs;
  bool _observerRegistered = false;

  bool get isPending => _timer != null;

  void ensureInitialized() {
    if (_observerRegistered) return;
    WidgetsBinding.instance.addObserver(this);
    _observerRegistered = true;
  }

  /// Starts a one-shot timer to reopen [AlarmScreenView] with alarm audio.
  void schedule(Map<String, dynamic> alarmArgs) {
    ensureInitialized();
    cancel();
    _pendingArgs = Map<String, dynamic>.from(alarmArgs);
    _timer = Timer(snoozeDelay, () {
      _timer = null;
      final args = _pendingArgs;
      _pendingArgs = null;
      if (args == null) return;
      unawaited(_fire(args));
    });
    if (kDebugMode) {
      debugPrint(
        '[Snooze] Foreground timer scheduled (${snoozeDelay.inMinutes} min)',
      );
    }
  }

  void cancel() {
    if (_timer != null && kDebugMode) {
      debugPrint('[Snooze] Foreground timer cancelled');
    }
    _timer?.cancel();
    _timer = null;
    _pendingArgs = null;
  }

  /// Snooze FCM while a foreground timer is active would duplicate playback.
  bool shouldIgnoreSnoozeNotification() {
    return isPending &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        cancel();
      case AppLifecycleState.resumed:
        break;
    }
  }

  Future<void> _fire(Map<String, dynamic> args) async {
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    if (kDebugMode) {
      debugPrint('[Snooze] Foreground timer fired — opening alarm screen');
    }
    await PushNotificationService.instance.stopAllAlarmPlayback();
    if (Get.currentRoute == AppRoutes.alarmScreen) return;
    Get.toNamed(AppRoutes.alarmScreen, arguments: args);
  }
}
