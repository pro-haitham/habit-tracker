import 'dart:convert';

class Habit {
  final int? id;
  final String monthKey; // Format: 'YYYY-MM'
  final int weekNumber; // 1 to 5
  final String habitName;
  final int sortOrder;
  final List<int> completions; // Length 7: 0 = empty, 1 = completed, 2 = skipped
  final int weeklyTarget; // 1 to 7, default 7
  final int? reminderHour; // 0 to 23
  final int? reminderMinute; // 0 to 59

  Habit({
    this.id,
    required this.monthKey,
    required this.weekNumber,
    required this.habitName,
    required this.sortOrder,
    List<int>? completions,
    int? weeklyTarget,
    this.reminderHour,
    this.reminderMinute,
  })  : completions = completions ?? List.filled(7, 0),
        weeklyTarget = weeklyTarget ?? 7;

  Habit copyWith({
    int? id,
    String? monthKey,
    int? weekNumber,
    String? habitName,
    int? sortOrder,
    List<int>? completions,
    int? weeklyTarget,
    int? reminderHour,
    int? reminderMinute,
    bool clearReminder = false,
  }) {
    return Habit(
      id: id ?? this.id,
      monthKey: monthKey ?? this.monthKey,
      weekNumber: weekNumber ?? this.weekNumber,
      habitName: habitName ?? this.habitName,
      sortOrder: sortOrder ?? this.sortOrder,
      completions: completions != null
          ? List<int>.from(completions)
          : List<int>.from(this.completions),
      weeklyTarget: weeklyTarget ?? this.weeklyTarget,
      reminderHour: clearReminder ? null : (reminderHour ?? this.reminderHour),
      reminderMinute: clearReminder ? null : (reminderMinute ?? this.reminderMinute),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'month_key': monthKey,
      'week_number': weekNumber,
      'habit_name': habitName,
      'sort_order': sortOrder,
      'completions': jsonEncode(completions),
      'weekly_target': weeklyTarget,
      'reminder_hour': reminderHour,
      'reminder_minute': reminderMinute,
    };
  }

  factory Habit.fromMap(Map<String, dynamic> map) {
    List<int> parsedCompletions = List.filled(7, 0);
    if (map['completions'] != null) {
      try {
        final decoded = jsonDecode(map['completions'] as String);
        if (decoded is List) {
          parsedCompletions = List<int>.generate(7, (i) {
            if (i >= decoded.length) return 0;
            final item = decoded[i];
            if (item == true) return 1;
            if (item == false) return 0;
            if (item is int) return item;
            return 0;
          });
        }
      } catch (_) {}
    }

    return Habit(
      id: map['id'] as int?,
      monthKey: map['month_key'] as String? ?? '',
      weekNumber: map['week_number'] as int? ?? 1,
      habitName: map['habit_name'] as String? ?? '',
      sortOrder: map['sort_order'] as int? ?? 0,
      completions: parsedCompletions,
      weeklyTarget: map['weekly_target'] as int? ?? 7,
      reminderHour: map['reminder_hour'] as int?,
      reminderMinute: map['reminder_minute'] as int?,
    );
  }
}
