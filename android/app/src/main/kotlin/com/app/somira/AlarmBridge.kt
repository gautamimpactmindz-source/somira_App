package com.app.somira

import android.content.Context
import org.json.JSONObject

/**
 * Routes alarm/snooze FCM payloads through [AlarmScheduler] → [AlarmTriggerReceiver]
 * → [AlarmForegroundService] so alarm audio plays from a foreground notification.
 */
object AlarmBridge {
    fun scheduleFromRemoteMessage(
        context: Context,
        data: Map<String, String>,
        notificationTitle: String? = null,
        notificationBody: String? = null,
    ) {
        val type = data["type"]?.trim()?.lowercase() ?: return
        if (type != "alarm" && type != "snooze") return
        scheduleFromPayload(
            context,
            buildPayloadJson(data, notificationTitle, notificationBody, type),
        )
    }

    fun scheduleFromPayload(context: Context, payload: String) {
        val trimmed = payload.trim()
        if (trimmed.isEmpty()) return
        AlarmScheduler.scheduleImmediate(context.applicationContext, trimmed)
    }

    fun buildPayloadJson(
        data: Map<String, String>,
        notificationTitle: String?,
        notificationBody: String?,
        type: String,
    ): String {
        return JSONObject().apply {
            put("type", type)
            for ((key, value) in data) {
                put(key, value)
            }
            put(
                "title",
                data["title"]?.trim().takeUnless { it.isNullOrEmpty() }
                    ?: notificationTitle?.trim().takeUnless { it.isNullOrEmpty() }
                    ?: "Wake Me Gently",
            )
            put(
                "body",
                data["body"]?.trim().takeUnless { it.isNullOrEmpty() }
                    ?: notificationBody?.trim().takeUnless { it.isNullOrEmpty() }
                    ?: "Alarm reminder",
            )
        }.toString()
    }
}
