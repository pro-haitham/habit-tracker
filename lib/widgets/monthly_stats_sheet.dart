import 'dart:math';
import 'package:flutter/material.dart';
import '../models/habit.dart';
import '../models/app_settings.dart';
import '../l10n/app_localizations.dart';
import 'dashed_pill_header.dart';
import 'year_in_pixels_widget.dart';

class MonthlyStatsSheet extends StatefulWidget {
  final Map<int, List<Habit>> weeklyHabits;
  final List<Habit> yearHabits;
  final int currentYear;
  final String activeMonthDisplay;
  final ThemeColors themeColors;
  final ValueChanged<DateTime> onSelectMonth;

  const MonthlyStatsSheet({
    super.key,
    required this.weeklyHabits,
    required this.yearHabits,
    required this.currentYear,
    required this.activeMonthDisplay,
    required this.themeColors,
    required this.onSelectMonth,
  });

  @override
  State<MonthlyStatsSheet> createState() => _MonthlyStatsSheetState();
}

class _MonthlyStatsSheetState extends State<MonthlyStatsSheet> {
  bool _showAnnualView = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    double totalProgressSum = 0;
    int habitWeekCount = 0;
    Map<String, int> habitCounts = {};
    Map<int, double> weekCompletionRates = {};

    widget.weeklyHabits.forEach((weekNum, habits) {
      double weekSum = 0;
      int validHabitCount = 0;

      for (final h in habits) {
        if (h.habitName.trim().isEmpty) continue; // Ignore empty blank habit lines

        final completedCount = h.completions.where((c) => c == 1).length;
        final skippedCount = h.completions.where((c) => c == 2).length;

        final effectiveTarget = max(1, h.weeklyTarget - skippedCount);
        final progress = min(1.0, completedCount / effectiveTarget);

        weekSum += progress;
        validHabitCount++;
        totalProgressSum += progress;
        habitWeekCount++;

        habitCounts[h.habitName] = (habitCounts[h.habitName] ?? 0) + completedCount;
      }

      weekCompletionRates[weekNum] = validHabitCount == 0 ? 0.0 : (weekSum / validHabitCount);
    });

    final overallPercentage = habitWeekCount == 0 ? 0.0 : (totalProgressSum / habitWeekCount);

    String topHabit = 'None';
    int topHabitCount = 0;
    habitCounts.forEach((name, count) {
      if (count > topHabitCount) {
        topHabitCount = count;
        topHabit = name;
      }
    });

    int maxStreak = 0;
    int tempStreak = 0;

    widget.weeklyHabits.forEach((_, habits) {
      for (int day = 0; day < 7; day++) {
        bool dayAnyCompletedOrSkipped = habits.any(
            (h) => h.habitName.isNotEmpty && (h.completions[day] == 1 || h.completions[day] == 2));
        if (dayAnyCompletedOrSkipped) {
          tempStreak++;
          if (tempStreak > maxStreak) maxStreak = tempStreak;
        } else {
          tempStreak = 0;
        }
      }
    });
    int currentStreak = tempStreak;

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(20.0),
        decoration: BoxDecoration(
          color: widget.themeColors.cardBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24.0)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: widget.themeColors.textColor.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Header Row Responsive Layout
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _showAnnualView ? 'Annual Overview' : l10n.translate('monthly_overview'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'serif',
                            fontFamilyFallback: const ['Georgia', 'Times New Roman'],
                            color: widget.themeColors.textColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _showAnnualView ? '${widget.currentYear}' : widget.activeMonthDisplay,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: widget.themeColors.textColor.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () {
                      setState(() {
                        _showAnnualView = !_showAnnualView;
                      });
                    },
                    icon: Icon(
                      _showAnnualView ? Icons.calendar_view_month : Icons.grid_on,
                      size: 16,
                      color: widget.themeColors.textColor,
                    ),
                    label: Text(
                      _showAnnualView ? 'Monthly' : 'Annual Grid',
                      style: TextStyle(
                        fontSize: 12,
                        color: widget.themeColors.textColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_showAnnualView) ...[
                YearInPixelsWidget(
                  year: widget.currentYear,
                  yearHabits: widget.yearHabits,
                  themeColors: widget.themeColors,
                  onSelectMonth: (monthDate) {
                    widget.onSelectMonth(monthDate);
                    Navigator.pop(context);
                  },
                ),
              ] else ...[
                // Overall Progress Card
                Container(
                  padding: const EdgeInsets.all(14.0),
                  decoration: BoxDecoration(
                    color: widget.themeColors.backgroundColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: widget.themeColors.outlineColor.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            l10n.translate('overall_completion'),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: widget.themeColors.textColor,
                            ),
                          ),
                          Text(
                            '${(overallPercentage * 100).toStringAsFixed(1)}%',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: widget.themeColors.textColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: overallPercentage,
                          minHeight: 8,
                          backgroundColor: widget.themeColors.outlineColor.withValues(alpha: 0.15),
                          color: const Color(0xFF73B8A7),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                // Streak & Top Habit Row
                Row(
                  children: [
                    Expanded(
                      child: _buildStatBox(
                        title: l10n.translate('active_streak'),
                        value: '$currentStreak days',
                        subtitle: 'Best: $maxStreak days',
                        themeColors: widget.themeColors,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildStatBox(
                        title: l10n.translate('top_habit'),
                        value: topHabit,
                        subtitle: topHabitCount > 0 ? '$topHabitCount check-ins' : 'No entries yet',
                        themeColors: widget.themeColors,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Weekly Breakdown
                Text(
                  l10n.translate('weekly_breakdown'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'serif',
                    fontFamilyFallback: const ['Georgia', 'Times New Roman'],
                    color: widget.themeColors.textColor,
                  ),
                ),
                const SizedBox(height: 8),
                ...weekCompletionRates.entries.map((entry) {
                  final wNum = entry.key;
                  final rate = entry.value;
                  final wTheme = WeekTheme.getForWeek(wNum, isDark: widget.themeColors.isDark);

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 60,
                          child: Text(
                            '${l10n.translate('week_title')} $wNum',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: widget.themeColors.textColor,
                            ),
                          ),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: rate,
                              minHeight: 6,
                              backgroundColor: wTheme.tintColor,
                              color: wTheme.borderColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '${(rate * 100).round()}%',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: widget.themeColors.textColor,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatBox({
    required String title,
    required String value,
    required String subtitle,
    required ThemeColors themeColors,
  }) {
    return Container(
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: themeColors.backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: themeColors.outlineColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: themeColors.textColor.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: themeColors.textColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 11,
              color: themeColors.textColor.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}
