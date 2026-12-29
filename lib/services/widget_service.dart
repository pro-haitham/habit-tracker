import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import '../models/habit.dart';

class WidgetService {
  static const MethodChannel _widgetChannel = MethodChannel('com.habittracker/widget');

  static Future<void> updateTodayWidget({
    required List<Habit> allHabits,
    required String monthDisplay,
  }) async {
    if (kIsWeb) return;

    try {
      final now = DateTime.now();
      final dayIndex = now.weekday % 7; // 0=Sun, 1=Mon, ..., 6=Sat
      final todayStr = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

      final List<Map<String, dynamic>> widgetHabits = [];

      final validHabits = allHabits.where((h) => h.habitName.trim().isNotEmpty).toList();

      for (final habit in validHabits) {
        final completedToday = habit.completions[dayIndex] == 1;

        // Calculate current streak
        int currentStreak = 0;
        for (int i = dayIndex; i >= 0; i--) {
          if (habit.completions[i] == 1 || habit.completions[i] == 2) {
            currentStreak++;
          } else {
            break;
          }
        }

        final List<String> completionDates = [];
        if (completedToday) {
          completionDates.add(todayStr);
        }

        const weekColors = {
          1: '#E07A85',
          2: '#68B3A0',
          3: '#C28C2C',
          4: '#3E6399',
          5: '#8B7BB8',
        };

        widgetHabits.add({
          'id': habit.id ?? habit.sortOrder,
          'title': habit.habitName,
          'streak': currentStreak > 0 ? '$currentStreak day streak' : 'Target: ${habit.weeklyTarget}x/wk',
          'completedToday': completedToday,
          'colorHex': weekColors[habit.weekNumber] ?? '#E07A85',
          'completionDates': completionDates,
        });
      }

      final jsonStr = jsonEncode(widgetHabits);

      // 1. Native MethodChannel sync
      try {
        await _widgetChannel.invokeMethod('syncHabits', {
          'habitsJson': jsonStr,
        });
      } catch (e) {
        debugPrint('Native widget MethodChannel sync fallback: $e');
      }

      // 2. home_widget plugin sync
      try {
        await HomeWidget.saveWidgetData<String>('widget_habits_json', jsonStr);
        await HomeWidget.updateWidget(
          name: 'HabitTrackerWidgetProvider',
          androidName: 'HabitTrackerWidgetProvider',
        );
      } catch (e) {
        debugPrint('HomeWidget fallback error: $e');
      }
    } catch (e) {
      debugPrint('WidgetService update error: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> getPendingWidgetToggles() async {
    if (kIsWeb) return [];
    try {
      final String? jsonStr = await _widgetChannel.invokeMethod<String>('getPendingWidgetToggles');
      if (jsonStr == null || jsonStr.isEmpty) return [];
      final List<dynamic> list = jsonDecode(jsonStr);
      return list.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    } catch (e) {
      debugPrint('Error getting pending widget toggles: $e');
      return [];
    }
  }
}
