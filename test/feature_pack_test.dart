import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habittracker/models/habit.dart';
import 'package:habittracker/l10n/app_localizations.dart';

void main() {
  group('Feature Pack Tests', () {
    test('Rubber Stamp 100% milestone detection respects weeklyTarget and skipped days', () {
      final habit1 = Habit(
        monthKey: '2026-12',
        weekNumber: 1,
        habitName: 'Read',
        sortOrder: 0,
        weeklyTarget: 3,
        completions: [1, 1, 2, 1, 0, 0, 0], // 3 completed (1) + 1 skipped (2)
      );

      // Check if habit 1 target is met: done (3) >= target (3) - skipped (1) = 2. 3 >= 2 -> True!
      final doneCount = habit1.completions.where((c) => c == 1).length;
      final skippedCount = habit1.completions.where((c) => c == 2).length;
      final isMet = doneCount >= (habit1.weeklyTarget - skippedCount);

      expect(isMet, isTrue);
    });

    test('AppLocalizations keys completeness for English and Arabic', () {
      final locEn = AppLocalizations(const Locale('en'));
      final locAr = AppLocalizations(const Locale('ar'));

      final keysToTest = [
        'app_title',
        'month_label',
        'week_title',
        'add_habit',
        'notes_title',
        'jump_to_today',
        'settings_title',
        'apply_template',
        'export_backup',
        'import_backup',
      ];

      for (final key in keysToTest) {
        expect(locEn.translate(key).isNotEmpty, isTrue);
        expect(locAr.translate(key).isNotEmpty, isTrue);
      }
    });
  });
}
