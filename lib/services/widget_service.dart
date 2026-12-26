import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import '../models/habit.dart';

class WidgetService {
  static Future<void> updateTodayWidget({
    required List<Habit> currentWeekHabits,
    required String monthDisplay,
  }) async {
    if (kIsWeb) return;

    try {
      final now = DateTime.now();
      final dayIndex = now.weekday % 7; // 0=Sun, 1=Mon, ..., 6=Sat
      final days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
      final todayName = days[dayIndex];

      final habitNames = currentWeekHabits
          .where((h) => h.habitName.trim().isNotEmpty)
          .map((h) {
            final state = h.completions[dayIndex];
            final mark = state == 1 ? "✓" : (state == 2 ? "—" : "○");
            return '$mark ${h.habitName}';
          })
          .join('\n');

      await HomeWidget.saveWidgetData<String>('today_date', '$todayName, $monthDisplay');
      await HomeWidget.saveWidgetData<String>('today_habits', habitNames.isEmpty ? 'No habits set for today' : habitNames);

      await HomeWidget.updateWidget(
        name: 'HabitTrackerWidgetProvider',
        androidName: 'HabitTrackerWidgetProvider',
      );
    } catch (e) {
      debugPrint('HomeWidget update error: $e');
    }
  }
}
