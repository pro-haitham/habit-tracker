import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:habittracker/models/habit.dart';
import 'package:habittracker/services/backup_service.dart';

void main() {
  group('Habit Model & 3-State Tests', () {
    test('Habit 3-state serialization to and from Map', () {
      final habit = Habit(
        id: 1,
        monthKey: '2026-12',
        weekNumber: 1,
        habitName: 'Read 30 mins',
        sortOrder: 0,
        completions: [1, 0, 2, 0, 0, 1, 0], // 1=completed, 0=empty, 2=skipped
        weeklyTarget: 3,
      );

      final map = habit.toMap();
      expect(map['id'], 1);
      expect(map['month_key'], '2026-12');
      expect(map['week_number'], 1);
      expect(map['habit_name'], 'Read 30 mins');
      expect(map['sort_order'], 0);
      expect(map['completions'], '[1,0,2,0,0,1,0]');
      expect(map['weekly_target'], 3);

      final reconstructed = Habit.fromMap(map);
      expect(reconstructed.id, 1);
      expect(reconstructed.monthKey, '2026-12');
      expect(reconstructed.weekNumber, 1);
      expect(reconstructed.habitName, 'Read 30 mins');
      expect(reconstructed.sortOrder, 0);
      expect(reconstructed.completions, [1, 0, 2, 0, 0, 1, 0]);
      expect(reconstructed.weeklyTarget, 3);
    });

    test('Backward compatibility: Habit.fromMap parses boolean completions from schema_version 1', () {
      final legacyMap = {
        'id': 5,
        'month_key': '2026-12',
        'week_number': 2,
        'habit_name': 'Legacy Habit',
        'sort_order': 1,
        'completions': '[true, false, true, false, false, true, false]',
        // weekly_target missing
      };

      final habit = Habit.fromMap(legacyMap);
      expect(habit.completions, [1, 0, 1, 0, 0, 1, 0]); // true -> 1, false -> 0
      expect(habit.weeklyTarget, 7); // defaults to 7
    });

    test('BackupService imports schema_version 1 JSON cleanly', () async {
      final v1Json = jsonEncode({
        'schema_version': 1,
        'created_at': '2026-12-01T00:00:00.000',
        'habits': [
          {
            'id': 10,
            'month_key': '2026-12',
            'week_number': 1,
            'habit_name': 'V1 Import Habit',
            'sort_order': 0,
            'completions': '[true, false, false, true, false, false, false]',
          }
        ],
        'settings': {'theme_mode': 'warmBeige'},
      });

      final success = await BackupService.restoreBackupJson(v1Json);
      expect(success, isTrue);
    });
  });
}
