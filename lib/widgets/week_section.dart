import 'package:flutter/material.dart';
import '../models/habit.dart';
import '../models/app_settings.dart';
import 'dashed_pill_header.dart';
import 'habit_row.dart';

class WeekSection extends StatelessWidget {
  final int weekNumber;
  final List<Habit> habits;
  final bool isCurrentMonth;
  final int highlightedDayIndex;
  final MarkStyle markStyle;
  final WeekPalette palette;
  final bool isCompleted100;
  final bool soundEnabled;
  final Color textColor;
  final bool isDark;
  final int firstDayOfWeek;
  final Function(Habit habit, String newName, int? remHour, int? remMin) onUpdateHabitName;
  final Function(Habit habit, int dayIndex) onToggleCompletion;
  final Function(Habit habit, int dayIndex) onToggleSkipped;
  final Function(Habit habit, int target) onWeeklyTargetChanged;
  final Function(int oldIndex, int newIndex) onReorderHabits;
  final Function(Habit habit) onDeleteHabit;
  final VoidCallback onAddHabit;

  const WeekSection({
    super.key,
    required this.weekNumber,
    required this.habits,
    required this.isCurrentMonth,
    required this.highlightedDayIndex,
    required this.markStyle,
    required this.palette,
    required this.isCompleted100,
    required this.soundEnabled,
    required this.textColor,
    required this.isDark,
    this.firstDayOfWeek = DateTime.saturday,
    required this.onUpdateHabitName,
    required this.onToggleCompletion,
    required this.onToggleSkipped,
    required this.onWeeklyTargetChanged,
    required this.onReorderHabits,
    required this.onDeleteHabit,
    required this.onAddHabit,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashedPillHeader(
            weekNumber: weekNumber,
            isCurrentMonth: isCurrentMonth,
            highlightedDayIndex: highlightedDayIndex,
            palette: palette,
            isCompleted100: isCompleted100,
            textColor: textColor,
            isDark: isDark,
            firstDayOfWeek: firstDayOfWeek,
          ),
          const SizedBox(height: 8.0),
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: habits.length,
            onReorder: onReorderHabits,
            itemBuilder: (context, index) {
              final habit = habits[index];
              return HabitRow(
                key: ValueKey('habit_row_${habit.id}_${habit.weekNumber}_${habit.sortOrder}'),
                habit: habit,
                index: index,
                markStyle: markStyle,
                soundEnabled: soundEnabled,
                textColor: textColor,
                isDark: isDark,
                onNameAndReminderChanged: (newName, remHour, remMin) {
                  onUpdateHabitName(habit, newName, remHour, remMin);
                },
                onToggleCompletion: (dayIndex) {
                  onToggleCompletion(habit, dayIndex);
                },
                onToggleSkipped: (dayIndex) {
                  onToggleSkipped(habit, dayIndex);
                },
                onWeeklyTargetChanged: (target) {
                  onWeeklyTargetChanged(habit, target);
                },
                onDelete: () {
                  onDeleteHabit(habit);
                },
              );
            },
          ),
          const SizedBox(height: 4.0),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: textColor.withValues(alpha: 0.6),
                padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.0),
              ),
              onPressed: onAddHabit,
              icon: const Icon(Icons.add, size: 14),
              label: const Text(
                '+ Add habit',
                style: TextStyle(
                  fontSize: 12,
                  fontFamily: 'serif',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
