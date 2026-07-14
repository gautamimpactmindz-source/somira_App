import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'package:somira/app/app.dart';
import '../services/app_audio_shutdown_service.dart';
import 'package:somira/app/modules/sleep/services/night_audio_service.dart';
import 'package:somira/app/shared/auth/auth_storage.dart';
import 'package:somira/app/shared/config/api_config.dart';
import 'package:somira/firebase_options.dart';

/// FCM background isolate entry (must be a top-level function).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    final data = Map<String, dynamic>.from(message.data);
    final type = data['type']?.toString().trim().toLowerCase();
    if (defaultTargetPlatform == TargetPlatform.android &&
        isWakeStyleNotificationType(type)) {
      await _triggerNativeAndroidAlarmFromBackground(message);
      return;
    }
    await _showBackgroundLocalNotification(message);
  } catch (e) {
    if (kDebugMode) {
      debugPrint('[FCM] background handler failed: $e');
    }
  }
}

Future<void> _triggerNativeAndroidAlarmFromBackground(
  RemoteMessage message,
) async {
  const channel = MethodChannel(_alarmBridgeChannelName);
  final data = Map<String, dynamic>.from(message.data);
  final title = _firstNonEmptyBackground([
    message.notification?.title,
    data['title']?.toString(),
  ]);
  final body = _firstNonEmptyBackground([
    message.notification?.body,
    data['body']?.toString(),
  ]);
  final incomingType = data['type']?.toString().trim().toLowerCase();
  final payload = jsonEncode({
    ...data,
    'type': isWakeStyleNotificationType(incomingType) ? incomingType : 'alarm',
    'title': title ?? 'Wake Me Gently',
    'body': body ?? 'Alarm reminder',
  });
  try {
    await channel.invokeMethod<void>('triggerNativeAlarmFromFlutter', {
      'payload': payload,
    });
    if (kDebugMode) {
      debugPrint('[FCM] background native alarm scheduled');
    }
  } catch (e) {
    if (kDebugMode) {
      debugPrint('[FCM] background native alarm failed: $e');
    }
    await _showBackgroundLocalNotification(message);
  }
}

String? _firstNonEmptyBackground(List<String?> values) {
  for (final value in values) {
    final trimmed = value?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      return trimmed;
    }
  }
  return null;
}

const String _androidNotificationChannelId = 'alarm_override_channel';
const String _androidAlarmChannelId = 'alarm_exact_channel';
const String _fcmTokenStorageKey = 'fcm_token';
const String _saveTokenPath = '/save-token';
const String _bgAndroidNotifyTag = 'fcm_bg_alarm';
const int _nightFlowAlarmNotificationId = 900001;
const String _alarmBridgeChannelName = 'somira/alarm_bridge';
const String _defaultAlarmSoundKey = 'sleep_1_evening_breeze';
const String _snoozeAlarmScreenArgsKey = 'snooze_alarm_screen_args';

/// Opens [AlarmScreenView] — includes post-snooze pushes from the backend.
bool isWakeStyleNotificationType(String? type) {
  final normalized = type?.trim().toLowerCase();
  return normalized == 'alarm' || normalized == 'snooze';
}

Future<void> _showBackgroundLocalNotification(RemoteMessage message) async {
  final data = Map<String, dynamic>.from(message.data);
  final local = FlutterLocalNotificationsPlugin();
  const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
  const iosInit = DarwinInitializationSettings(
    requestAlertPermission: false,
    requestBadgePermission: false,
    requestSoundPermission: false,
  );
  await local.initialize(
    settings: const InitializationSettings(android: androidInit, iOS: iosInit),
  );

  final soundKey = _extractBackgroundSoundKey(data) ?? _defaultAlarmSoundKey;
  final titleCandidate =
      message.notification?.title ?? data['title']?.toString();
  final bodyCandidate = message.notification?.body ?? data['body']?.toString();
  final title = (titleCandidate?.trim().isNotEmpty ?? false)
      ? titleCandidate!.trim()
      : 'Somira';
  final body = (bodyCandidate?.trim().isNotEmpty ?? false)
      ? bodyCandidate!.trim()
      : 'Alarm reminder';
  final channelId = '${_androidNotificationChannelId}_$soundKey';
  final channelName = 'General ($soundKey)';

  final androidPlugin = local
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  if (androidPlugin != null) {
    // Android channels are immutable after creation; recreate custom-sound
    // channels to avoid stale/silent settings from prior runs.
    await androidPlugin.deleteNotificationChannel(channelId: channelId);
    await androidPlugin.createNotificationChannel(
      AndroidNotificationChannel(
        channelId,
        channelName,
        description: 'Somira updates and reminders',
        importance: Importance.high,
        playSound: true,
        sound: RawResourceAndroidNotificationSound(soundKey),
      ),
    );
  }

  await local.show(
    id: DateTime.now().millisecondsSinceEpoch & 0x7fffffff,
    title: title,
    body: body,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: 'Somira updates and reminders',
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.alarm,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        fullScreenIntent: true,
        playSound: true,
        ticker: _bgAndroidNotifyTag,
        sound: RawResourceAndroidNotificationSound(soundKey),
      ),
      iOS: DarwinNotificationDetails(sound: '${_iosSoundBaseName(soundKey)}.wav'),
    ),
    payload: data.isNotEmpty ? jsonEncode(data) : null,
  );
}

String? _extractBackgroundSoundKey(Map<String, dynamic> data) {
  final raw = data['soundKey']?.toString().trim().isNotEmpty == true
      ? data['soundKey']?.toString().trim()
      : data['sound']?.toString().trim();
  if (raw == null || raw.isEmpty) return null;
  final sanitized = raw.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_\.]'), '');
  if (sanitized.isEmpty) return null;
  final dot = sanitized.lastIndexOf('.');
  if (dot > 0) return sanitized.substring(0, dot);
  return sanitized;
}

String _iosSoundBaseName(String soundKey) {
  final dot = soundKey.lastIndexOf('.');
  if (dot > 0) return soundKey.substring(0, dot);
  return soundKey;
}

/// Firebase Cloud Messaging + foreground display via [flutter_local_notifications].
class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  final AudioPlayer _notificationAlarmPlayer =
      AppAudioShutdownService.trackPlayer();
  static const MethodChannel _alarmBridge = MethodChannel(
    _alarmBridgeChannelName,
  );

  int _localNotifyId = 0;
  int _tokenRetryAttempt = 0;
  int _notificationAlarmPlaySession = 0;
  bool _alarmScreenNavigationInFlight = false;
  static bool _timezoneInitialized = false;

  /// Wired from [SleepViewController.onInit] to stop night sleep when alarm opens.
  Future<void> Function()? stopSleepForAlarm;

  String? get cachedToken => GetStorage().read<String>(_fcmTokenStorageKey);
  bool get isNotificationAlarmPlaybackActive =>
      _notificationAlarmPlayer.playing;
  Stream<PlayerState> get notificationAlarmPlayerStateStream =>
      _notificationAlarmPlayer.playerStateStream;

  Future<String?> getToken() => _messaging.getToken();

  /// Saved when the user snoozes so the follow-up push can reopen the same alarm UI.
  Future<void> cacheAlarmScreenArgsForSnooze(Map<String, dynamic> args) async {
    await GetStorage().write(_snoozeAlarmScreenArgsKey, args);
  }

  Map<String, dynamic>? _cachedSnoozeAlarmScreenArgs() {
    final raw = GetStorage().read(_snoozeAlarmScreenArgsKey);
    if (raw is Map) {
      return Map<String, dynamic>.from(
        raw.map((k, v) => MapEntry(k.toString(), v)),
      );
    }
    return null;
  }

  /// Opens the alarm screen once, preventing duplicate routes/audio sources.
  Future<void> openAlarmScreen(Map<String, dynamic> arguments) async {
    if (!AuthStorage.instance.isLoggedIn) return;
    if (Get.currentRoute == AppRoutes.alarmScreen) {
      if (kDebugMode) {
        debugPrint('[Alarm] screen already visible — skipping duplicate open');
      }
      return;
    }
    if (_alarmScreenNavigationInFlight) {
      if (kDebugMode) {
        debugPrint('[Alarm] navigation in flight — skipping duplicate open');
      }
      return;
    }
    _alarmScreenNavigationInFlight = true;
    try {
      try {
        await stopSleepForAlarm?.call();
      } catch (_) {}
      await stopAllAlarmPlayback();
      await Get.toNamed(AppRoutes.alarmScreen, arguments: arguments);
    } finally {
      _alarmScreenNavigationInFlight = false;
    }
  }

  /// Sync current FCM token to backend after auth changes.
  ///
  /// Keep [forceRegenerate] false by default because deleting tokens can
  /// temporarily invalidate delivery until Firebase issues a new one.
  Future<void> regenerateAndSyncToken({bool forceRegenerate = false}) async {
    final previousToken = cachedToken?.trim();
    if (forceRegenerate) {
      try {
        await _messaging.deleteToken();
      } catch (e) {
        if (kDebugMode) {
          debugPrint('[FCM] deleteToken failed: $e');
        }
      }
    }
    await _syncToken();
    var freshToken = cachedToken?.trim();
    if (freshToken == null || freshToken.isEmpty) {
      for (var i = 0; i < 3; i++) {
        await Future<void>.delayed(Duration(seconds: i + 1));
        await _syncToken();
        freshToken = cachedToken?.trim();
        if (freshToken != null && freshToken.isNotEmpty) {
          break;
        }
      }
    }
    if ((freshToken == null || freshToken.isEmpty) &&
        previousToken != null &&
        previousToken.isNotEmpty) {
      await GetStorage().write(_fcmTokenStorageKey, previousToken);
      await _sendTokenToBackend(previousToken);
      if (kDebugMode) {
        debugPrint('[FCM] fallback to previous cached token');
      }
    }
  }

  /// Call after [Firebase.initializeApp] and [GetStorage.init].
  Future<void> init() async {
    if (Firebase.apps.isEmpty) return;
    AppAudioShutdownService.stopExternalAlarms =
        PushNotificationService.instance.stopAllAlarmPlayback;
    _ensureTimezoneInitialized();
    await _initAndroidAlarmBridge();

    await _initLocalPlugin();
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: false,
      badge: false,
      sound: false,
    );

    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    if (kDebugMode) {
      debugPrint('[FCM] authorizationStatus=${settings.authorizationStatus}');
    }

    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      return;
    }

    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      final iosPlugin = _local
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      await iosPlugin?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
    }
    final androidPlugin = _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.requestExactAlarmsPermission();

    await _syncToken();
    _messaging.onTokenRefresh.listen((token) {
      unawaited(GetStorage().write(_fcmTokenStorageKey, token));
      unawaited(_sendTokenToBackend(token));
    });

    FirebaseMessaging.onMessage.listen(_onForegroundMessage);

    final initial = await _messaging.getInitialMessage();
    if (initial != null) {
      _onNotificationOpened(initial);
    }
    FirebaseMessaging.onMessageOpenedApp.listen(_onNotificationOpened);
  }

  Future<void> _initLocalPlugin() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _local.initialize(
      settings: const InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      ),
      onDidReceiveNotificationResponse: _onLocalNotificationTap,
    );

    const channel = AndroidNotificationChannel(
      _androidNotificationChannelId,
      'General',
      description: 'Somira updates and reminders',
      importance: Importance.high,
      playSound: true,
      sound: RawResourceAndroidNotificationSound(_defaultAlarmSoundKey),
    );
    const alarmChannel = AndroidNotificationChannel(
      _androidAlarmChannelId,
      'Exact Alarm',
      description: 'Scheduled wake-up alarms',
      importance: Importance.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound(_defaultAlarmSoundKey),
    );

    final androidPlugin = _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.createNotificationChannel(channel);
    await androidPlugin?.createNotificationChannel(alarmChannel);
  }

  Future<void> _initAndroidAlarmBridge() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    _alarmBridge.setMethodCallHandler((call) async {
      if (call.method == 'onAlarmIntent') {
        final payload = call.arguments?.toString();
        if (payload != null && payload.isNotEmpty) {
          await _handleNativeAlarmPayload(payload);
        }
        return;
      }
      if (call.method == 'onAppTaskRemoved') {
        await AppAudioShutdownService.stopAllAppAudio(
          reason: 'android_task_removed',
        );
      }
    });
    try {
      final payload = await _alarmBridge.invokeMethod<String>(
        'getInitialAlarmPayload',
      );
      if (payload != null && payload.isNotEmpty) {
        await _handleNativeAlarmPayload(payload);
      }
    } catch (_) {}
  }

  void _ensureTimezoneInitialized() {
    if (_timezoneInitialized) return;
    tz.initializeTimeZones();
    _timezoneInitialized = true;
  }

  Future<void> scheduleExactNightAlarm({
    required DateTime alarmTimeLocal,
    String title = 'Wake Me Gently',
    String body = 'Tap to begin your morning flow',
  }) async {
    _ensureTimezoneInitialized();
    if (defaultTargetPlatform != TargetPlatform.android) return;
    final now = DateTime.now();
    var target = alarmTimeLocal;
    while (!target.isAfter(now)) {
      target = target.add(const Duration(days: 1));
    }
    final tzTarget = tz.TZDateTime.from(target, tz.local);
    await _local.zonedSchedule(
      id: _nightFlowAlarmNotificationId,
      title: title,
      body: body,
      scheduledDate: tzTarget,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _androidAlarmChannelId,
          'Exact Alarm',
          channelDescription: 'Scheduled wake-up alarms',
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          fullScreenIntent: true,
          sound: RawResourceAndroidNotificationSound(_defaultAlarmSoundKey),
          playSound: true,
        ),
      ),
      payload: jsonEncode(<String, dynamic>{'type': 'alarm'}),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
    if (kDebugMode) {
      debugPrint('[FCM] exact alarm scheduled at $target');
    }
  }

  Future<void> cancelExactNightAlarm() async {
    await _local.cancel(id: _nightFlowAlarmNotificationId);
  }

  /// Stops playback, cancels the OS exact alarm, and clears snooze replay args.
  Future<void> clearAlarmSessionState() async {
    await stopAllAlarmPlayback();
    await cancelExactNightAlarm();
    await GetStorage().remove(_snoozeAlarmScreenArgsKey);
  }

  Future<void> _syncToken() async {
    try {
      final token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        _tokenRetryAttempt = 0;
        await GetStorage().write(_fcmTokenStorageKey, token);
        await _sendTokenToBackend(token);
        if (kDebugMode) {
          debugPrint('[FCM] token=$token');
        }
      }
    } on FirebaseException catch (e) {
      // iOS: can happen right after permission is granted, before APNs token exists.
      if (e.code == 'apns-token-not-set') {
        _scheduleTokenRetry();
        return;
      }
      if (kDebugMode) {
        debugPrint('[FCM] getToken failed code=${e.code} message=${e.message}');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FCM] getToken failed: $e');
      }
    }
  }

  void _scheduleTokenRetry() {
    _tokenRetryAttempt = (_tokenRetryAttempt + 1).clamp(1, 8);
    final seconds = (1 << (_tokenRetryAttempt - 1)).clamp(1, 60);
    if (kDebugMode) {
      debugPrint(
        '[FCM] APNs token not ready; retrying getToken in ${seconds}s',
      );
    }
    Timer(Duration(seconds: seconds), () {
      unawaited(_syncToken());
    });
  }

  Future<void> _sendTokenToBackend(String token) async {
    final trimmedToken = token.trim();
    if (trimmedToken.isEmpty) return;
    final accessToken = AuthStorage.instance.accessToken?.trim();
    if (accessToken == null || accessToken.isEmpty) {
      // Token can be synced later once user logs in.
      return;
    }
    final platform = defaultTargetPlatform == TargetPlatform.iOS
        ? 'ios'
        : defaultTargetPlatform == TargetPlatform.android
        ? 'android'
        : 'unknown';
    final uri = Uri.parse('${ApiConfig.apiBaseUrl}$_saveTokenPath');
    try {
      final response = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $accessToken',
            },
            body: jsonEncode({'platform': platform, 'token': trimmedToken}),
          )
          .timeout(const Duration(seconds: 20));
      if (kDebugMode) {
        debugPrint(
          '[FCM] save-token status=${response.statusCode} body=${response.body}',
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FCM] save-token failed: $e');
      }
    }
  }

  void _onLocalNotificationTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload != null && payload.isNotEmpty) {
      try {
        final decoded = jsonDecode(payload);
        if (decoded is Map) {
          final data = Map<String, dynamic>.from(
            decoded.map((k, v) => MapEntry(k.toString(), v)),
          );
          unawaited(_handleNotificationData(data));
        }
      } catch (_) {}
    }
    if (kDebugMode) {
      debugPrint('[FCM] local tap payload=${response.payload}');
    }
  }

  void _onNotificationOpened(RemoteMessage message) {
    unawaited(_handleNotificationData(Map<String, dynamic>.from(message.data)));
    if (kDebugMode) {
      debugPrint('[FCM] opened data=${message.data}');
    }
  }

  Future<void> _onForegroundMessage(RemoteMessage message) async {
    final notification = message.notification;
    final data = Map<String, dynamic>.from(message.data);
    if (kDebugMode) {
      debugPrint('[FCM] foreground data=$data');
    }
    final type = data['type']?.toString().trim().toLowerCase();
    final soundKey = _extractSoundKey(data) ?? _defaultAlarmSoundKey;
    final title = _firstNonEmpty([
      notification?.title,
      data['title']?.toString(),
    ]);
    final body = _firstNonEmpty([notification?.body, data['body']?.toString()]);

    // App is already open — show alarm UI here. Native FGS only helps in background.
    if (isWakeStyleNotificationType(type)) {
      final merged = Map<String, dynamic>.from(data);
      if (title != null) merged['title'] = title;
      if (body != null) merged['body'] = body;
      await _handleNotificationData(merged);
      return;
    }

    if (title == null && body == null) return;

    final android = notification?.android;
    final resolvedTitle = title ?? 'Somira';
    final resolvedBody = body ?? 'Alarm reminder';
    final androidChannelId = '${_androidNotificationChannelId}_$soundKey';
    final androidChannelName = 'General ($soundKey)';
    _localNotifyId = (_localNotifyId + 1) & 0x7fffffff;

    try {
      await _ensureAndroidNotificationChannel(
        channelId: androidChannelId,
        channelName: androidChannelName,
        soundKey: soundKey,
      );
      await _local.show(
        id: _localNotifyId,
        title: resolvedTitle,
        body: resolvedBody,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            androidChannelId,
            androidChannelName,
            channelDescription: 'Somira updates and reminders',
            importance: Importance.high,
            priority: Priority.high,
            category: AndroidNotificationCategory.alarm,
            audioAttributesUsage: AudioAttributesUsage.alarm,
            icon: android?.smallIcon,
            playSound: true,
            sound: RawResourceAndroidNotificationSound(soundKey),
          ),
          iOS: DarwinNotificationDetails(
            sound: '${_iosSoundBaseName(soundKey)}.wav',
          ),
        ),
        payload: data.isNotEmpty ? jsonEncode(data) : null,
      );
      if (kDebugMode) {
        debugPrint(
          '[FCM] local show success id=$_localNotifyId soundKey=$soundKey title=$resolvedTitle body=$resolvedBody',
        );
      }
      if (isWakeStyleNotificationType(type)) {
        unawaited(_playNotificationAlarmForThirtySeconds(data));
        unawaited(_handleNotificationData(data));
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FCM] local show failed: $e');
      }
    }
  }

  Future<void> _handleNotificationData(Map<String, dynamic> data) async {
    if (!AuthStorage.instance.isLoggedIn) return;

    final type = data['type']?.toString().trim().toLowerCase() ?? '';
    if (!isWakeStyleNotificationType(type)) return;

    final cached = type == 'snooze' ? _cachedSnoozeAlarmScreenArgs() : null;
    var alarmAudioUrl = _trimmedOrNull(data['alarmAudioUrl']);
    alarmAudioUrl ??= _trimmedOrNull(data['soundUrl']);
    alarmAudioUrl ??= _trimmedOrNull(cached?['alarmAudioUrl']);
    alarmAudioUrl ??= await _resolveAlarmAudioUrlFromData(data);

    final title =
        _trimmedOrNull(data['title']) ??
        _trimmedOrNull(cached?['popupTitle']) ??
        'Wake Me Gently';
    final defaultSubtitle = type == 'snooze'
        ? 'Snooze — tap to wake gently'
        : 'Ocean + Breathwork';
    final body =
        _trimmedOrNull(data['body']) ??
        _trimmedOrNull(cached?['popupSubtitle']) ??
        defaultSubtitle;
    final backgroundAsset =
        _trimmedOrNull(cached?['backgroundAsset']) ??
        'assets/images/morningBck.png';

    await openAlarmScreen(<String, dynamic>{
      'backgroundAsset': backgroundAsset,
      'popupTitle': title,
      'popupSubtitle': body,
      'alarmAudioUrl': alarmAudioUrl,
    });
  }

  Future<void> _handleNativeAlarmPayload(String payload) async {
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map) return;
      final data = Map<String, dynamic>.from(
        decoded.map((k, v) => MapEntry(k.toString(), v)),
      );
      await _handleNotificationData(data);
    } catch (_) {}
  }

  Future<void> _triggerNativeAndroidAlarm({
    required Map<String, dynamic> data,
    required String title,
    required String body,
  }) async {
    final incomingType = data['type']?.toString().trim().toLowerCase();
    final payload = jsonEncode({
      ...data,
      'type': isWakeStyleNotificationType(incomingType) ? incomingType : 'alarm',
      'title': title,
      'body': body,
    });
    try {
      await _alarmBridge.invokeMethod<void>('triggerNativeAlarmFromFlutter', {
        'payload': payload,
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FCM] native alarm bridge failed: $e');
      }
    }
  }

  Future<String?> _resolveAlarmAudioUrlFromData(
    Map<String, dynamic> data,
  ) async {
    try {
      final items = await NightAudioService.instance.fetchNightAudio();
      if (items.isEmpty) return null;

      final soundId = _trimmedOrNull(data['soundId']);
      if (soundId != null) {
        for (final item in items) {
          if (item.id.trim() == soundId && item.audioUrl.trim().isNotEmpty) {
            return item.audioUrl.trim();
          }
        }
      }

      final soundName = _trimmedOrNull(data['soundName'])?.toLowerCase();
      if (soundName != null) {
        for (final item in items) {
          final itemName = item.name.trim().toLowerCase();
          if (itemName == soundName && item.audioUrl.trim().isNotEmpty) {
            return item.audioUrl.trim();
          }
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _playNotificationAlarmForThirtySeconds(
    Map<String, dynamic> data,
  ) async {
    final url =
        _trimmedOrNull(data['soundUrl']) ??
        _trimmedOrNull(data['alarmAudioUrl']);
    if (url == null) return;
    final session = ++_notificationAlarmPlaySession;
    try {
      await _notificationAlarmPlayer.stop();
      await _notificationAlarmPlayer.setAudioSource(
        AudioSource.uri(Uri.parse(url)),
      );
      await _notificationAlarmPlayer.setLoopMode(LoopMode.one);
      await _notificationAlarmPlayer.play();
      if (kDebugMode) {
        debugPrint(
          '[FCM] notification alarm playback started in loop url=$url session=$session',
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FCM] notification alarm playback failed: $e');
      }
    }
  }

  Future<void> stopNotificationAlarmPlayback() async {
    _notificationAlarmPlaySession++;
    try {
      await _notificationAlarmPlayer.stop();
    } catch (_) {}
  }

  Future<void> stopAllAlarmPlayback() async {
    await stopNotificationAlarmPlayback();
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _alarmBridge.invokeMethod<void>('stopNativeAlarm');
      } catch (_) {}
    }
  }

  Future<void> _ensureAndroidNotificationChannel({
    required String channelId,
    required String channelName,
    String? soundKey,
  }) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    final androidPlugin = _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin == null) return;
    if (soundKey != null) {
      // Android channels are immutable after creation; recreate custom-sound
      // channels to avoid stale/silent settings from prior runs.
      await androidPlugin.deleteNotificationChannel(channelId: channelId);
    }
    final channel = AndroidNotificationChannel(
      channelId,
      channelName,
      description: 'Somira updates and reminders',
      importance: Importance.high,
      playSound: true,
      sound: soundKey == null
          ? null
          : RawResourceAndroidNotificationSound(soundKey),
    );
    await androidPlugin.createNotificationChannel(channel);
  }

  String? _extractSoundKey(Map<String, dynamic> data) {
    final raw =
        _trimmedOrNull(data['soundKey']) ?? _trimmedOrNull(data['sound']);
    if (raw == null) return null;
    final sanitized = raw.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_\.]'), '');
    if (sanitized.isEmpty) return null;
    final dot = sanitized.lastIndexOf('.');
    if (dot > 0) return sanitized.substring(0, dot);
    return sanitized;
  }


  String? _firstNonEmpty(List<String?> values) {
    for (final value in values) {
      final trimmed = value?.trim();
      if (trimmed != null && trimmed.isNotEmpty) {
        return trimmed;
      }
    }
    return null;
  }

  String? _trimmedOrNull(Object? value) {
    final s = value?.toString().trim();
    if (s == null || s.isEmpty) return null;
    return s;
  }
}
