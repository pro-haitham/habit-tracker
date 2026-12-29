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
    private val WIDGET_PREFS = "HabitWidgetPrefs"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val intentExtras = intent?.extras
        if (intentExtras != null) {
            appWidgetId = intentExtras.getInt(
                AppWidgetManager.EXTRA_APPWIDGET_ID,
                AppWidgetManager.INVALID_APPWIDGET_ID
            )
        }

        // Set RESULT_CANCELED by default so host app knows if user backs out
        val resultCanceled = Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
        setResult(RESULT_CANCELED, resultCanceled)

        if (appWidgetId == AppWidgetManager.INVALID_APPWIDGET_ID) {
            finish()
            return
        }

        setContentView(R.layout.activity_widget_config)

        val listView = findViewById<ListView>(R.id.habits_list)
        val emptyContainer = findViewById<View>(R.id.empty_container)
        val openAppButton = findViewById<Button>(R.id.btn_open_app)

        val prefs = getSharedPreferences(WIDGET_PREFS, Context.MODE_PRIVATE)
        val habitsJsonStr = prefs.getString("habits_json", null)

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

                prefs.edit().putInt("widget_habit_$appWidgetId", selectedHabitId).commit()

                val appWidgetManager = AppWidgetManager.getInstance(this)
                HabitTrackerWidgetProvider.updateAppWidget(this, appWidgetManager, appWidgetId)

                val resultOk = Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                setResult(RESULT_OK, resultOk)
                finish()
            }
        }
    }
}
