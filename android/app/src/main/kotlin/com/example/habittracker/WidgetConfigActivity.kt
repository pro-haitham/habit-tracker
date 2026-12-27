package com.example.habittracker

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.view.View
import android.widget.ArrayAdapter
import android.widget.Button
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
        val emptyContainer = findViewById<View>(R.id.empty_container)
        val openAppButton = findViewById<Button>(R.id.btn_open_app)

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
                    val title = obj.optString("title", "")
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
            listView.visibility = View.GONE
            emptyContainer.visibility = View.VISIBLE
            openAppButton.setOnClickListener {
                val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
                if (launchIntent != null) {
                    startActivity(launchIntent)
                }
                finish()
            }
        } else {
            listView.visibility = View.VISIBLE
            emptyContainer.visibility = View.GONE
            val adapter = ArrayAdapter(this, android.R.layout.simple_list_item_1, habitTitles)
            listView.adapter = adapter

            listView.setOnItemClickListener { _, _, position, _ ->
                val selectedHabitId = habitIds[position]

                prefs.edit().putInt("widget_habit_$appWidgetId", selectedHabitId).apply()

                val appWidgetManager = AppWidgetManager.getInstance(this)
                HabitTrackerWidgetProvider.updateAppWidget(this, appWidgetManager, appWidgetId)

                val resultValue = Intent()
                resultValue.putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                setResult(RESULT_OK, resultValue)
                finish()
            }
        }
    }
}
