package com.app.somira

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import org.json.JSONObject

class AlarmForegroundService : Service() {
    private var mediaPlayer: MediaPlayer? = null
    private var wakeLock: PowerManager.WakeLock? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                stopAlarmAndService()
                return START_NOT_STICKY
            }

            ACTION_START -> {
                val payload = intent.getStringExtra(MainActivity.ALARM_PAYLOAD_EXTRA)
                    ?: return START_NOT_STICKY
                acquireWakeLock()
                val soundResId = resolveSoundResourceId(payload)
                createAlarmChannelIfNeeded(soundResId)
                val notification = buildAlarmNotification(payload, soundResId)
                startForeground(NOTIFICATION_ID, notification)
                startAlarmAudio(soundResId)
                return START_STICKY
            }
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        releaseWakeLock()
        stopPlayer()
        super.onDestroy()
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        stopAlarmAndService()
        super.onTaskRemoved(rootIntent)
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun buildAlarmNotification(payload: String, soundResId: Int): Notification {
        val json = runCatching { JSONObject(payload) }.getOrNull()
        val title = json?.optString("title")?.takeIf { !it.isNullOrBlank() } ?: "Wake Me Gently"
        val body = json?.optString("body")?.takeIf { !it.isNullOrBlank() } ?: "Alarm reminder"
        val soundUri = Uri.parse("android.resource://$packageName/$soundResId")

        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(MainActivity.ALARM_PAYLOAD_EXTRA, payload)
        }
        val openPendingIntent = PendingIntent.getActivity(
            this,
            3001,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val stopIntent = Intent(this, AlarmForegroundService::class.java).apply {
            action = ACTION_STOP
        }
        val stopPendingIntent = PendingIntent.getService(
            this,
            3002,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(false)
            .setOngoing(true)
            .setSound(soundUri)
            .setDefaults(NotificationCompat.DEFAULT_VIBRATE)
            .setVibrate(longArrayOf(0, 500, 250, 500))
            .setFullScreenIntent(openPendingIntent, true)
            .setContentIntent(openPendingIntent)
            .addAction(0, "Stop", stopPendingIntent)
            .build()
    }

    private fun resolveSoundResourceId(payload: String): Int {
        val soundKey = runCatching {
            val json = JSONObject(payload)
            val raw = json.optString("soundKey", json.optString("sound", "sleep_1_evening_breeze"))
            raw.trim().lowercase().replace(Regex("[^a-z0-9_\\.]"), "")
        }.getOrDefault("sleep_1_evening_breeze")
        val normalized = soundKey.substringBeforeLast('.').ifBlank { "sleep_1_evening_breeze" }
        return resources.getIdentifier(normalized, "raw", packageName)
            .takeIf { it != 0 }
            ?: R.raw.sleep_1_evening_breeze
    }

    private fun startAlarmAudio(soundResId: Int) {
        stopPlayer()
        mediaPlayer = MediaPlayer.create(this, soundResId)?.apply {
            isLooping = true
            setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build(),
            )
            start()
        }
    }

    private fun stopPlayer() {
        mediaPlayer?.runCatching {
            stop()
            reset()
            release()
        }
        mediaPlayer = null
    }

    private fun stopAlarmAndService() {
        stopPlayer()
        releaseWakeLock()
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun acquireWakeLock() {
        releaseWakeLock()
        val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        wakeLock = powerManager.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "somira:alarm_wake",
        ).apply {
            setReferenceCounted(false)
            acquire(10 * 60 * 1000L)
        }
    }

    private fun releaseWakeLock() {
        wakeLock?.runCatching {
            if (isHeld) release()
        }
        wakeLock = null
    }

    private fun createAlarmChannelIfNeeded(soundResId: Int) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val soundUri = Uri.parse("android.resource://$packageName/$soundResId")
        val audioAttributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

        val existing = manager.getNotificationChannel(CHANNEL_ID)
        if (existing != null) {
            if (existing.sound != soundUri) {
                manager.deleteNotificationChannel(CHANNEL_ID)
            } else {
                return
            }
        }

        val channel = NotificationChannel(
            CHANNEL_ID,
            "Alarm Full Screen",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Full-screen alarm alerts"
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            setSound(soundUri, audioAttributes)
            enableVibration(true)
            vibrationPattern = longArrayOf(0, 500, 250, 500)
            setBypassDnd(true)
        }
        manager.createNotificationChannel(channel)
    }

    companion object {
        const val ACTION_START = "com.app.somira.action.START_ALARM_SERVICE"
        const val ACTION_STOP = "com.app.somira.action.STOP_ALARM_SERVICE"
        private const val CHANNEL_ID = "alarm_fullscreen_channel"
        private const val NOTIFICATION_ID = 900777

        fun stopService(context: Context) {
            val stopIntent = Intent(context, AlarmForegroundService::class.java).apply {
                action = ACTION_STOP
            }
            context.startService(stopIntent)
        }
    }
}
