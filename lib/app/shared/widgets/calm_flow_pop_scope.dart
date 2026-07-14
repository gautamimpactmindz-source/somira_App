import 'dart:async';

import 'package:flutter/material.dart';

import '../services/freemium_paywall_service.dart';

/// Runs [onExit] when the user presses the system back button (Android/iOS).
///
/// Use the same [onExit] handler as [CustomTopAppBar.onBackPressed] so audio
/// stops consistently for app-bar and system-back exits.
class CalmFlowPopScope extends StatelessWidget {
  const CalmFlowPopScope({
    super.key,
    required this.onExit,
    required this.child,
  });

  final Future<void> Function() onExit;
  final Widget child;

  /// App-bar back actions should use this so Trigger C matches system back.
  static Future<void> runExit(Future<void> Function() onExit) async {
    await onExit();
    FreemiumPaywallService.maybeShowExitSessionPaywall();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        unawaited(() async {
          await onExit();
          FreemiumPaywallService.maybeShowExitSessionPaywall();
        }());
      },
      child: child,
    );
  }
}
