import 'package:get/get.dart';

import '../../modules/morning/controllers/morning_controller.dart';
import '../../modules/sleep/controllers/sleep_sound_selection_controller.dart';
import '../../modules/sleep/controllers/sleep_view_controller.dart';
import '../../modules/sleep/services/sleep_alarm_preferences.dart';
import '../notifications/push_notification_service.dart';

/// Clears all locally scheduled or playing alarms when the user signs out.
class AlarmSessionCleanup {
  AlarmSessionCleanup._();

  static Future<void> clearForLogout() async {
    await SleepAlarmPreferences.clearLocalTime();
    await PushNotificationService.instance.clearAlarmSessionState();

    if (Get.isRegistered<SleepViewController>()) {
      Get.find<SleepViewController>().resetAfterLogout();
    }
    if (Get.isRegistered<SleepSoundSelectionController>()) {
      Get.find<SleepSoundSelectionController>().resetAfterLogout();
    }
    if (Get.isRegistered<MorningController>()) {
      await Get.find<MorningController>().stopAllMorningSounds();
    }
  }
}
