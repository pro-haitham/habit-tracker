import 'package:flutter/material.dart';
import '../models/habit.dart';
import '../models/app_settings.dart';
import 'dashed_pill_header.dart';
import 'habit_row.dart';

class WeekSection extends StatelessWidget {
  final int weekNumber;
  final List<Habit> habits;
  final Function(Habit habit, String newName) onUpdateHabitName;
  final Function(Habit habit, int dayIndex) onToggleCompletion;
  final Function(Habit habit, int dayIndex) onToggleSkipped;
  final Function(Habit habit, int target) onWeeklyTargetChanged;
  final Function(Habit habit) onDeleteHabit;
  final VoidCallback onAddHabit;
  final Function(int oldIndex, int newIndex) onReorderHabits;
  final double dayColumnWidth;
  final bool isCurrentMonth;
  final int highlightedDayIndex;
  final MarkStyle markStyle;
  final WeekPalette palette;
  final bool isCompleted100;
  final bool soundEnabled;
  final Color textColor;
  final bool isDark;

  const WeekSection({
    super.key,
    required this.weekNumber,
    required this.habits,
    required this.onUpdateHabitName,
    required this.onToggleCompletion,
    required this.onToggleSkipped,
    required this.onWeeklyTargetChanged,
    required this.onDeleteHabit,
    required this.onAddHabit,
    required this.onReorderHabits,
    this.dayColumnWidth = 32.0,
    this.isCurrentMonth = false,
    this.highlightedDayIndex = -1,
    this.markStyle = MarkStyle.pastelFill,
    this.palette = WeekPalette.classic,
    this.isCompleted100 = false,
    this.soundEnabled = false,
    this.textColor = const Color(0xFF3D2E28),
    this.isDark = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Dashed Pill Header for Week X
          DashedPillHeader(
            weekNumber: weekNumber,
            dayColumnWidth: dayColumnWidth,
            isCurrentMonth: isCurrentMonth,
            highlightedDayIndex: highlightedDayIndex,
            textColor: textColor,
            isDark: isDark,
            palette: palette,
            isCompleted100: isCompleted100,
          ),
          const SizedBox(height: 6.0),
          // Reorderable Habit Rows List
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: habits.length,
            // ignore: deprecated_member_use
            onReorder: onReorderHabits,
            itemBuilder: (context, index) {
              final habit = habits[index];
              return HabitRow(
                key: ValueKey('habit_${habit.id}_${habit.weekNumber}_${habit.sortOrder}'),
                habit: habit,
                index: index,
                dayColumnWidth: dayColumnWidth,
                markStyle: markStyle,
                soundEnabled: soundEnabled,
                textColor: textColor,
                isDark: isDark,
                onNameChanged: (newName) => onUpdateHabitName(habit, newName),
                onToggleCompletion: (dayIndex) => onToggleCompletion(habit, dayIndex),
                onToggleSkipped: (dayIndex) => onToggleSkipped(habit, dayIndex),
                onWeeklyTargetChanged: (target) => onWeeklyTargetChanged(habit, target),
                onDelete: () => onDeleteHabit(habit),
              );
            },
          ),
          // Add Habit Button
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onAddHabit,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 4.0),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: Icon(
                Icons.add,
                size: 16,
                color: textColor,
              ),
              label: Text(
                'Add habit',
                style: TextStyle(
                  color: textColor,
                  fontSize: 12,
                  fontFamily: 'monospace',
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
