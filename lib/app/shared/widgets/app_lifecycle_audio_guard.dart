import 'dart:async';

import 'package:flutter/widgets.dart';

import '../services/app_audio_shutdown_service.dart';

/// Stops all app audio when the Flutter engine is shutting down.
class AppLifecycleAudioGuard extends StatefulWidget {
  const AppLifecycleAudioGuard({super.key, required this.child});

  final Widget child;

  @override
  State<AppLifecycleAudioGuard> createState() => _AppLifecycleAudioGuardState();
}

class _AppLifecycleAudioGuardState extends State<AppLifecycleAudioGuard>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      unawaited(
        AppAudioShutdownService.stopAllAppAudio(reason: 'lifecycle_detached'),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
