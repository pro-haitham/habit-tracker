package com.example.habittracker

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.widget.ArrayAdapter
import android.widget.ListView
import org.json.JSONArray

class WidgetConfigActivity : Activity() {

    private var appWidgetId = AppWidgetManager.INVALID_APPWIDGET_ID

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setResult(RESULT_CANCELED)

        setContentView(R.layout.activity_widget_config)

        val intent = intent
        val extras = intent.extras
        if (extras != null) {
            appWidgetId = extras.getInt(
                AppWidgetManager.EXTRA_APPWIDGET_ID,
                AppWidgetManager.INVALID_APPWIDGET_ID
            )
        }

        if (appWidgetId == AppWidgetManager.INVALID_APPWIDGET_ID) {
            finish()
            return
        }

        val listView = findViewById<ListView>(R.id.habits_list)

        // Read habits from SharedPreferences (stored by Flutter HomeWidget)
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val habitsJsonStr = prefs.getString("flutter.widget_habits_json", null)

        val habitTitles = mutableListOf<String>()
        val habitIds = mutableListOf<Int>()

        if (!habitsJsonStr.isNullOrEmpty()) {
            try {
                val array = JSONArray(habitsJsonStr)
                for (i in 0 until array.length()) {
                    val obj = array.getJSONObject(i)
                    val id = obj.optInt("id", i)
                    val title = obj.optString("title", "Habit $i")
                    if (title.isNotBlank()) {
                        habitTitles.add(title)
                        habitIds.add(id)
                    }
                }
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }

        if (habitTitles.isEmpty()) {
            habitTitles.add("Default All Habits")
            habitIds.add(-1)
        }

        val adapter = ArrayAdapter(this, android.R.layout.simple_list_item_1, habitTitles)
        listView.adapter = adapter

        listView.setOnItemClickListener { _, _, position, _ ->
            val selectedHabitId = habitIds[position]

            // Save selected habitId for this appWidgetId
            prefs.edit().putInt("widget_habit_$appWidgetId", selectedHabitId).apply()

            // Trigger immediate widget update
            val appWidgetManager = AppWidgetManager.getInstance(this)
            HabitTrackerWidgetProvider.updateAppWidget(this, appWidgetManager, appWidgetId)

            val resultValue = Intent()
            resultValue.putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
            setResult(RESULT_OK, resultValue)
            finish()
        }
    }
}
