import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';

/// Locally persisted wake-up time chosen in sleep settings.
/// Snooze uses the backend + push/timer only and must not change this value.
class SleepAlarmPreferences {
  SleepAlarmPreferences._();

  static const _key = 'sleep_configured_alarm_local';

  static TimeOfDay? readLocalTime() {
    final raw = GetStorage().read(_key);
    if (raw is! String || raw.isEmpty) return null;
    final parts = raw.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return TimeOfDay(
      hour: hour.clamp(0, 23),
      minute: minute.clamp(0, 59),
    );
  }

  static Future<void> saveLocalTime(TimeOfDay time) async {
    await GetStorage().write(_key, '${time.hour}:${time.minute}');
  }

  static Future<void> clearLocalTime() async {
    await GetStorage().remove(_key);
  }

  /// First-time seed from API night flow; never overwrites an existing choice.
  static Future<void> seedFromUtcIfMissing(DateTime alarmUtc) async {
    if (readLocalTime() != null) return;
    final local = alarmUtc.toLocal();
    await saveLocalTime(
      TimeOfDay(hour: local.hour, minute: local.minute),
    );
  }
}
