package com.example.habittracker

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {

    companion object {
        private const val ALARMS_CHANNEL = "com.habittracker/alarms"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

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
    }
}
