package com.example.tickr

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import java.time.LocalDateTime
import java.time.ZoneId

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tickr/scheduled_reminders")
            .setMethodCallHandler { call, result ->
                if (call.method != "read") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                try {
                    result.success(readScheduledReminders())
                } catch (_: Exception) {
                    result.error("read_failed", "Unable to read saved reminders.", null)
                }
            }
    }

    private fun readScheduledReminders(): List<Map<String, Any?>> {
        // Private storage used by flutter_local_notifications 21 on Android.
        val key = "scheduled_notifications"
        val saved = getSharedPreferences(key, MODE_PRIVATE).getString(key, null)
            ?: return emptyList()
        val records = JSONArray(saved)
        return List(records.length()) { index ->
            val record = records.getJSONObject(index)
            val zone = record.getString("timeZoneName")
            val trigger = LocalDateTime.parse(record.getString("scheduledDateTime"))
                .atZone(ZoneId.of(zone))
                .toInstant()
            mapOf(
                "id" to record.getInt("id"),
                "title" to record.optString("title"),
                "body" to record.optString("body"),
                "triggerMillis" to trigger.toEpochMilli(),
            )
        }
    }
}
