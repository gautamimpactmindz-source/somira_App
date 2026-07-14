package com.app.somira

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var alarmChannel: MethodChannel? = null
    private var pendingAlarmPayload: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        alarmChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            ALARM_BRIDGE_CHANNEL
        ).also { channel ->
            channel.setMethodCallHandler { call: MethodCall, result: MethodChannel.Result ->
                when (call.method) {
                    "getInitialAlarmPayload" -> {
                        result.success(pendingAlarmPayload ?: extractAlarmPayload(intent))
                        pendingAlarmPayload = null
                    }

                    "stopNativeAlarm" -> {
                        AlarmForegroundService.stopService(this)
                        result.success(null)
                    }

                    "triggerNativeAlarmFromFlutter" -> {
                        val payload = call.argument<String>("payload")
                        if (payload.isNullOrBlank()) {
                            result.error("invalid_payload", "Missing alarm payload", null)
                            return@setMethodCallHandler
                        }
                        AlarmBridge.scheduleFromPayload(this, payload)
                        result.success(null)
                    }

                    else -> result.notImplemented()
                }
            }
        }
        dispatchAlarmIntent(intent)
    }

    override fun onNewIntent(intent: android.content.Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        dispatchAlarmIntent(intent)
    }

    private fun dispatchAlarmIntent(intent: android.content.Intent?) {
        val payload = extractAlarmPayload(intent) ?: return
        val channel = alarmChannel
        if (channel == null) {
            pendingAlarmPayload = payload
            return
        }
        channel.invokeMethod("onAlarmIntent", payload)
    }

    override fun onDestroy() {
        if (isFinishing && !isChangingConfigurations) {
            AlarmForegroundService.stopService(this)
            alarmChannel?.invokeMethod("onAppTaskRemoved", null)
        }
        super.onDestroy()
    }

    private fun extractAlarmPayload(intent: android.content.Intent?): String? {
        val payload = intent?.getStringExtra(ALARM_PAYLOAD_EXTRA)?.trim()
        if (payload.isNullOrEmpty()) return null
        return payload
    }

    companion object {
        const val ALARM_BRIDGE_CHANNEL = "somira/alarm_bridge"
        const val ALARM_PAYLOAD_EXTRA = "alarm_payload"
    }
}
