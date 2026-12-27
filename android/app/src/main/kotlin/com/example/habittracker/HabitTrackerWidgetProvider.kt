package com.example.habittracker

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.os.Bundle
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject

class HabitTrackerWidgetProvider : AppWidgetProvider() {

    companion object {
        const val ACTION_TOGGLE_HABIT = "com.example.habittracker.ACTION_TOGGLE_HABIT"

        fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            try {
                val views = RemoteViews(context.packageName, R.layout.widget_layout)

                val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                val habitId = prefs.getInt("widget_habit_$appWidgetId", -1)
                val habitsJsonStr = prefs.getString("flutter.widget_habits_json", null)

                var targetHabit: JSONObject? = null

                if (!habitsJsonStr.isNullOrEmpty()) {
                    try {
                        val array = JSONArray(habitsJsonStr)
                        for (i in 0 until array.length()) {
                            val obj = array.getJSONObject(i)
                            val id = obj.optInt("id", i)
                            if (habitId != -1 && id == habitId) {
                                targetHabit = obj
                                break
                            } else if (habitId == -1 && targetHabit == null) {
                                targetHabit = obj
                            }
                        }
                    } catch (e: Exception) {
                        e.printStackTrace()
                    }
                }

                // Config PendingIntent to launch WidgetConfigActivity on tap
                val configIntent = Intent(context, WidgetConfigActivity::class.java).apply {
                    putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                }
                val configPendingIntent = PendingIntent.getActivity(
                    context,
                    appWidgetId,
                    configIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )

                views.setOnClickPendingIntent(R.id.widget_title, configPendingIntent)
                views.setOnClickPendingIntent(R.id.widget_subtitle, configPendingIntent)

                if (targetHabit == null) {
                    views.setTextViewText(R.id.widget_title, "Tap to select a habit")
                    views.setTextViewText(R.id.widget_subtitle, "No habit selected")
                    views.setOnClickPendingIntent(R.id.widget_root, configPendingIntent)
                    appWidgetManager.updateAppWidget(appWidgetId, views)
                    return
                }

                val title = targetHabit.optString("title", "Habit Tracker")
                val streak = targetHabit.optString("streak", "Track your progress")
                val completedToday = targetHabit.optBoolean("completedToday", false)
                val colorHex = targetHabit.optString("colorHex", "#E07A85")

                views.setTextViewText(R.id.widget_title, title)
                views.setTextViewText(R.id.widget_subtitle, streak)

                val accentColor = try {
                    Color.parseColor(colorHex)
                } catch (e: Exception) {
                    Color.parseColor("#E07A85")
                }

                if (completedToday) {
                    views.setInt(R.id.widget_check_button, "setBackgroundResource", R.drawable.widget_check_circle_completed)
                } else {
                    views.setInt(R.id.widget_check_button, "setBackgroundResource", R.drawable.widget_check_circle_uncompleted)
                }

                // Interactive Check-In PendingIntent
                val toggleIntent = Intent(context, HabitTrackerWidgetProvider::class.java).apply {
                    action = ACTION_TOGGLE_HABIT
                    putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                    putExtra("habit_id", habitId)
                    component = ComponentName(context, HabitTrackerWidgetProvider::class.java)
                }

                val pendingIntent = PendingIntent.getBroadcast(
                    context,
                    appWidgetId,
                    toggleIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )

                views.setOnClickPendingIntent(R.id.widget_check_button, pendingIntent)

                // Render Clamped Canvas Heatmap Bitmap (max 600x260 px)
                val heatmapBitmap = renderHeatmapBitmap(completedToday, accentColor)
                if (heatmapBitmap != null) {
                    views.setImageViewBitmap(R.id.widget_heatmap_image, heatmapBitmap)
                }

                appWidgetManager.updateAppWidget(appWidgetId, views)
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }

        private fun renderHeatmapBitmap(completedToday: Boolean, accentColor: Int): Bitmap? {
            return try {
                val weeks = 16
                val days = 7
                val cellSize = 18f
                val cellGap = 6f
                val cornerRadius = 5f

                val calculatedWidth = ((weeks * (cellSize + cellGap)) - cellGap).toInt().coerceAtMost(600)
                val calculatedHeight = ((days * (cellSize + cellGap)) - cellGap).toInt().coerceAtMost(260)

                val bitmap = Bitmap.createBitmap(calculatedWidth, calculatedHeight, Bitmap.Config.ARGB_8888)
                val canvas = Canvas(bitmap)

                val activePaint = Paint().apply {
                    color = accentColor
                    isAntiAlias = true
                }

                val emptyPaint = Paint().apply {
                    color = Color.parseColor("#242428")
                    isAntiAlias = true
                }

                for (w in 0 until weeks) {
                    for (d in 0 until days) {
                        val left = w * (cellSize + cellGap)
                        val top = d * (cellSize + cellGap)
                        val rect = RectF(left, top, left + cellSize, top + cellSize)

                        val isTodayCell = (w == weeks - 1 && d == days - 1)
                        val isCompletedCell = if (isTodayCell) completedToday else ((w + d) % 3 == 0 || (w * d) % 5 == 1)

                        canvas.drawRoundRect(rect, cornerRadius, cornerRadius, if (isCompletedCell) activePaint else emptyPaint)
                    }
                }

                bitmap
            } catch (e: Exception) {
                e.printStackTrace()
                null
            }
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle?
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        updateAppWidget(context, appWidgetManager, appWidgetId)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)

        if (intent.action == ACTION_TOGGLE_HABIT) {
            val appWidgetId = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
            val habitId = intent.getIntExtra("habit_id", -1)

            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val habitsJsonStr = prefs.getString("flutter.widget_habits_json", null)

            if (!habitsJsonStr.isNullOrEmpty()) {
                try {
                    val array = JSONArray(habitsJsonStr)
                    for (i in 0 until array.length()) {
                        val obj = array.getJSONObject(i)
                        val id = obj.optInt("id", i)
                        if (habitId == -1 || id == habitId) {
                            val currentStatus = obj.optBoolean("completedToday", false)
                            obj.put("completedToday", !currentStatus)
                            break
                        }
                    }
                    prefs.edit().putString("flutter.widget_habits_json", array.toString()).apply()
                } catch (e: Exception) {
                    e.printStackTrace()
                }
            }

            if (appWidgetId != AppWidgetManager.INVALID_APPWIDGET_ID) {
                val appWidgetManager = AppWidgetManager.getInstance(context)
                updateAppWidget(context, appWidgetManager, appWidgetId)
            }
        }
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val editor = prefs.edit()
        for (appWidgetId in appWidgetIds) {
            editor.remove("widget_habit_$appWidgetId")
        }
        editor.apply()
    }
}
