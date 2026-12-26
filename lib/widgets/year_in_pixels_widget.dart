import 'package:flutter/material.dart';
import '../models/app_settings.dart';
import '../models/habit.dart';

class YearInPixelsWidget extends StatelessWidget {
  final int year;
  final List<Habit> yearHabits;
  final ThemeColors themeColors;
  final ValueChanged<DateTime> onSelectMonth;

  const YearInPixelsWidget({
    super.key,
    required this.year,
    required this.yearHabits,
    required this.themeColors,
    required this.onSelectMonth,
  });

  static const List<String> monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  @override
  Widget build(BuildContext context) {
    // Map habits by month (1..12)
    final Map<int, List<Habit>> habitsByMonth = {};
    for (int m = 1; m <= 12; m++) {
      final mKey = '$year-${m.toString().padLeft(2, '0')}';
      habitsByMonth[m] = yearHabits.where((h) => h.monthKey == mKey).toList();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Year in Pixels ($year)',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            fontFamily: 'serif',
            fontFamilyFallback: const ['Georgia', 'Times New Roman'],
            color: themeColors.textColor,
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(12, (mIdx) {
              final monthNum = mIdx + 1;
              final mName = monthNames[mIdx];
              final mHabits = habitsByMonth[monthNum] ?? [];
              final daysInMonth = DateUtils.getDaysInMonth(year, monthNum);

              return GestureDetector(
                onTap: () => onSelectMonth(DateTime(year, monthNum, 1)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: Column(
                    children: [
                      Text(
                        mName,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: themeColors.textColor,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Column(
                        children: List.generate(31, (dIdx) {
                          final dayNum = dIdx + 1;
                          if (dayNum > daysInMonth) {
                            return const SizedBox(width: 10, height: 10);
                          }

                          // Calculate completion ratio for this day in this month
                          // Day 1..31 maps to week number ((dayNum - 1) ~/ 7) + 1 and day index (dayNum - 1) % 7
                          final weekNum = ((dayNum - 1) ~/ 7) + 1;
                          final dayInWeek = (dayNum - 1) % 7;

                          final weekHabits = mHabits.where((h) => h.weekNumber == weekNum && h.habitName.isNotEmpty).toList();
                          double ratio = 0;

                          if (weekHabits.isNotEmpty) {
                            int done = 0;
                            int total = 0;
                            for (final h in weekHabits) {
                              final state = h.completions[dayInWeek];
                              if (state == 1) done++;
                              if (state != 2) total++; // Exclude skipped
                            }
                            ratio = total == 0 ? 0 : (done / total);
                          }

                          return Container(
                            width: 10,
                            height: 10,
                            margin: const EdgeInsets.symmetric(vertical: 1.0),
                            decoration: BoxDecoration(
                              color: ratio == 0
                                  ? themeColors.outlineColor.withValues(alpha: 0.08)
                                  : const Color(0xFF73B8A7).withValues(alpha: 0.25 + (ratio * 0.75)),
                              borderRadius: BorderRadius.circular(2),
                              border: Border.all(
                                color: themeColors.outlineColor.withValues(alpha: 0.15),
                                width: 0.5,
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}
