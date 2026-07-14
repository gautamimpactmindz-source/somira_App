import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get_storage/get_storage.dart';

import 'app/app.dart';
import 'app/modules/calm/views/calming_sound_journey_view.dart';
import 'app/shared/notifications/push_notification_service.dart';
import 'app/shared/startup/app_startup.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Must be registered before Firebase.initializeApp (see Firebase C Flutter docs).
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  await _initFirebase();
  await _forceStopLingeringAudioAfterHotRestart();
  await GetStorage.init();
  if (Firebase.apps.isNotEmpty) {
    await PushNotificationService.instance.init();
  }
  AppStartup.run();
  runApp(const OnboardingApp());
  // Delay heavy prefetch until first frame is rendered to avoid startup jank.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(
      Future<void>.delayed(
        const Duration(seconds: 2),
        JourneyVideoPreloadCache.instance.preloadAll,
      ),
    );
  });
}

Future<void> _initFirebase() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e, st) {
    if (kDebugMode) {
      debugPrint('Firebase.initializeApp skipped or failed: $e');
      debugPrint('$st');
    }
  }
}

Future<void> _forceStopLingeringAudioAfterHotRestart() async {
  try {
    final session = await AudioSession.instance;
    // Hot restart can leave native players from previous isolate briefly alive.
    // Deactivating the session here forces any orphaned playback to stop.
    await session.setActive(false);
  } catch (_) {}
}
