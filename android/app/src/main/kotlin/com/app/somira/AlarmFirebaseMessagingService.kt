package com.app.somira

import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage

/**
 * Handles data FCM for alarm/snooze. Schedules a native exact alarm that starts
 * [AlarmForegroundService] (notification + looping alarm audio).
 *
 * Backend should send **data-only** high-priority messages for alarms when the app
 * is backgrounded/killed. Notification+data payloads may not invoke this method on Android.
 */
class AlarmFirebaseMessagingService : FirebaseMessagingService() {
    override fun onMessageReceived(message: RemoteMessage) {
        val data = message.data
        if (data.isEmpty()) return

        AlarmBridge.scheduleFromRemoteMessage(
            context = this,
            data = data,
            notificationTitle = message.notification?.title,
            notificationBody = message.notification?.body,
        )
    }
}
