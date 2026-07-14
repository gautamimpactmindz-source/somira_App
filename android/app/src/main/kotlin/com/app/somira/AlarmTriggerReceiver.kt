package com.app.somira

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.content.ContextCompat

class AlarmTriggerReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action != ACTION_TRIGGER) return
        val payload = intent.getStringExtra(MainActivity.ALARM_PAYLOAD_EXTRA) ?: return
        val serviceIntent = Intent(context, AlarmForegroundService::class.java).apply {
            action = AlarmForegroundService.ACTION_START
            putExtra(MainActivity.ALARM_PAYLOAD_EXTRA, payload)
        }
        ContextCompat.startForegroundService(context, serviceIntent)
    }

    companion object {
        const val ACTION_TRIGGER = "com.app.somira.action.TRIGGER_ALARM"
    }
}
