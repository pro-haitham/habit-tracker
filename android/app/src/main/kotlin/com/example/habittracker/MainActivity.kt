package com.example.habittracker

import android.content.Context
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray

class MainActivity : FlutterFragmentActivity() {

    companion object {
        private const val ALARMS_CHANNEL = "com.habittracker/alarms"
        private const val WIDGET_CHANNEL = "com.habittracker/widget"
        private const val WIDGET_PREFS = "HabitWidgetPrefs"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Native AlarmManager MethodChannel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ALARMS_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "scheduleAlarm" -> {
                    val id = call.argument<Int>("id") ?: -1
                    val title = call.argument<String>("title") ?: ""
                    val hour = call.argument<Int>("hour") ?: -1
                    val minute = call.argument<Int>("minute") ?: -1

                    val triggerAtMillis = HabitAlarmScheduler.scheduleDailyAlarm(
                        context = applicationContext,
                        id = id,
                        title = title,
                        hour = hour,
                        minute = minute
                    )
                    result.success(triggerAtMillis)
                }

                "cancelAlarm" -> {
                    val id = call.argument<Int>("id") ?: -1
                    val cancelled = HabitAlarmScheduler.cancelAlarm(applicationContext, id)
                    result.success(cancelled)
                }

                "scheduleTestAlarm5s" -> {
                    val triggerAtMillis = HabitAlarmScheduler.scheduleTestAlarmIn5Seconds(applicationContext)
                    result.success(triggerAtMillis)
                }

                "getScheduledAlarms" -> {
                    val jsonStr = HabitAlarmScheduler.getSavedAlarmsJson(applicationContext)
                    result.success(jsonStr)
                }

                "canScheduleExactAlarms" -> {
                    val canExact = HabitAlarmScheduler.canScheduleExactAlarms(applicationContext)
                    result.success(canExact)
                }

                "openExactAlarmSettings" -> {
                    HabitAlarmScheduler.openExactAlarmSettings(applicationContext)
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }

        // Native Home Screen Widget MethodChannel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WIDGET_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "syncHabits" -> {
                    val habitsJson = call.argument<String>("habitsJson") ?: "[]"
                    try {
                        JSONArray(habitsJson) // Validate JSON
                        val prefs = getSharedPreferences(WIDGET_PREFS, Context.MODE_PRIVATE)
                        prefs.edit().putString("habits_json", habitsJson).commit()

                        HabitTrackerWidgetProvider.updateAllWidgets(applicationContext)
                        result.success(true)
                    } catch (e: Exception) {
                        e.printStackTrace()
                        result.error("INVALID_JSON", e.message, null)
                    }
                }

                "getPendingWidgetToggles" -> {
                    val prefs = getSharedPreferences(WIDGET_PREFS, Context.MODE_PRIVATE)
                    val pendingStr = prefs.getString("pending_toggles", "[]") ?: "[]"
                    prefs.edit().putString("pending_toggles", "[]").commit()
                    result.success(pendingStr)
                }

                else -> result.notImplemented()
            }
        }
    }
}
