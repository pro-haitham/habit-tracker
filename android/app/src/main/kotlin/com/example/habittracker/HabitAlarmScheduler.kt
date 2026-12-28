package com.example.habittracker

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

object HabitAlarmScheduler {

    private const val PREFS_NAME = "HabitAlarmPrefs"
    private const val KEY_SAVED_ALARMS = "saved_alarms"

    fun scheduleDailyAlarm(
        context: Context,
        id: Int,
        title: String,
        hour: Int,
        minute: Int
    ): Long {
        if (id <= 0 || hour !in 0..23 || minute !in 0..59) return -1L

        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

        val calendar = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }

        if (calendar.timeInMillis <= System.currentTimeMillis()) {
            calendar.add(Calendar.DAY_OF_YEAR, 1)
        }

        val triggerAtMillis = calendar.timeInMillis

        val intent = Intent(context, HabitAlarmReceiver::class.java).apply {
            putExtra("id", id)
            putExtra("title", title)
            putExtra("hour", hour)
            putExtra("minute", minute)
            putExtra("isTest", false)
        }

        val pendingIntent = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val showIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val showPendingIntent = PendingIntent.getActivity(
            context,
            id,
            showIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        if (canScheduleExactAlarms(context)) {
            alarmManager.setAlarmClock(
                AlarmManager.AlarmClockInfo(triggerAtMillis, showPendingIntent),
                pendingIntent
            )
        } else {
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                triggerAtMillis,
                pendingIntent
            )
        }

        saveAlarmToPrefs(context, id, title, hour, minute, triggerAtMillis)

        return triggerAtMillis
    }

    fun scheduleTestAlarmIn5Seconds(context: Context): Long {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val triggerAtMillis = System.currentTimeMillis() + 5000L
        val id = 99999

        val intent = Intent(context, HabitAlarmReceiver::class.java).apply {
            putExtra("id", id)
            putExtra("title", "Test Alarm (5s)")
            putExtra("hour", 0)
            putExtra("minute", 0)
            putExtra("isTest", true)
        }

        val pendingIntent = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val showIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val showPendingIntent = PendingIntent.getActivity(
            context,
            id,
            showIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        if (canScheduleExactAlarms(context)) {
            alarmManager.setAlarmClock(
                AlarmManager.AlarmClockInfo(triggerAtMillis, showPendingIntent),
                pendingIntent
            )
        } else {
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                triggerAtMillis,
                pendingIntent
            )
        }

        return triggerAtMillis
    }

    fun cancelAlarm(context: Context, id: Int): Boolean {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, HabitAlarmReceiver::class.java)

        val pendingIntent = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        alarmManager.cancel(pendingIntent)
        pendingIntent.cancel()

        removeAlarmFromPrefs(context, id)
        return true
    }

    fun rescheduleAll(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val jsonStr = prefs.getString(KEY_SAVED_ALARMS, null) ?: return

        try {
            val jsonArray = JSONArray(jsonStr)
            for (i in 0 until jsonArray.length()) {
                val obj = jsonArray.getJSONObject(i)
                val id = obj.optInt("id", -1)
                val title = obj.optString("title", "")
                val hour = obj.optInt("hour", -1)
                val minute = obj.optInt("minute", -1)

                if (id > 0 && title.isNotBlank() && hour in 0..23 && minute in 0..59) {
                    scheduleDailyAlarm(context, id, title, hour, minute)
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    fun canScheduleExactAlarms(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= 31) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarmManager.canScheduleExactAlarms()
        } else {
            true
        }
    }

    fun openExactAlarmSettings(context: Context) {
        if (Build.VERSION.SDK_INT >= 31) {
            try {
                val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                    data = Uri.parse("package:" + context.packageName)
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                }
                context.startActivity(intent)
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }
    }

    fun getSavedAlarmsJson(context: Context): String {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        return prefs.getString(KEY_SAVED_ALARMS, "[]") ?: "[]"
    }

    private fun saveAlarmToPrefs(
        context: Context,
        id: Int,
        title: String,
        hour: Int,
        minute: Int,
        triggerAtMillis: Long
    ) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val jsonStr = prefs.getString(KEY_SAVED_ALARMS, "[]") ?: "[]"

        try {
            val array = JSONArray(jsonStr)
            val updatedArray = JSONArray()

            for (i in 0 until array.length()) {
                val obj = array.getJSONObject(i)
                if (obj.optInt("id") != id) {
                    updatedArray.put(obj)
                }
            }

            val newObj = JSONObject().apply {
                put("id", id)
                put("title", title)
                put("hour", hour)
                put("minute", minute)
                put("triggerAtMillis", triggerAtMillis)
            }
            updatedArray.put(newObj)

            prefs.edit().putString(KEY_SAVED_ALARMS, updatedArray.toString()).apply()
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun removeAlarmFromPrefs(context: Context, id: Int) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val jsonStr = prefs.getString(KEY_SAVED_ALARMS, "[]") ?: "[]"

        try {
            val array = JSONArray(jsonStr)
            val updatedArray = JSONArray()

            for (i in 0 until array.length()) {
                val obj = array.getJSONObject(i)
                if (obj.optInt("id") != id) {
                    updatedArray.put(obj)
                }
            }

            prefs.edit().putString(KEY_SAVED_ALARMS, updatedArray.toString()).apply()
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }
}
