import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:habittracker/data/database_helper.dart';
import 'package:habittracker/models/habit.dart';

void main() {
  late Database db;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = await openDatabase(
      inMemoryDatabasePath,
      version: 3,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE habits (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            month_key TEXT NOT NULL,
            week_number INTEGER NOT NULL,
            habit_name TEXT NOT NULL,
            sort_order INTEGER NOT NULL,
            completions TEXT NOT NULL,
            weekly_target INTEGER NOT NULL DEFAULT 7
          )
        ''');

        await database.execute('''
          CREATE TABLE settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
      },
    );
    DatabaseHelper.setTestDatabase(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('DatabaseHelper reorder sort_order persistence', () async {
    final dbHelper = DatabaseHelper.instance;
    final h1 = Habit(id: 1, monthKey: '2026-12', weekNumber: 1, habitName: 'Alpha', sortOrder: 0);
    final h2 = Habit(id: 2, monthKey: '2026-12', weekNumber: 1, habitName: 'Beta', sortOrder: 1);

    await dbHelper.insertHabit(h1);
    await dbHelper.insertHabit(h2);

    // Swap order: Beta -> sortOrder 0, Alpha -> sortOrder 1
    final updatedList = [
      h2.copyWith(sortOrder: 0),
      h1.copyWith(sortOrder: 1),
    ];

    await dbHelper.updateHabitSortOrders(updatedList);

    final habits = await dbHelper.getHabitsForMonth('2026-12');
    expect(habits.first.habitName, 'Beta');
    expect(habits.first.sortOrder, 0);
    expect(habits.last.habitName, 'Alpha');
    expect(habits.last.sortOrder, 1);
  });

  test('Streak calculation preserves streak across skipped days (state == 2)', () {
    // 1 = completed, 2 = skipped, 0 = empty
    final week1Completions = [1, 1, 2, 1, 1, 0, 0]; // Day 2 is skipped

    int streak = 0;
    int maxStreak = 0;

    for (int day = 0; day < 7; day++) {
      final state = week1Completions[day];
      if (state == 1 || state == 2) { // Skipped days DO NOT break streak
        streak++;
        if (streak > maxStreak) maxStreak = streak;
      } else {
        streak = 0;
      }
    }

    expect(maxStreak, 5); // 2 completed + 1 skipped + 2 completed = 5 consecutive valid streak days!
  });

  test('Weekly Target frequency percentage calculation caps at 100%', () {
    final habitTarget3 = Habit(
      monthKey: '2026-12',
      weekNumber: 1,
      habitName: 'Gym',
      sortOrder: 0,
      weeklyTarget: 3,
      completions: [1, 1, 1, 1, 0, 0, 0], // 4 completed out of target 3
    );

    final completedCount = habitTarget3.completions.where((c) => c == 1).length; // 4
    final effectiveTarget = max(1, habitTarget3.weeklyTarget); // 3
    final rate = min(1.0, completedCount / effectiveTarget); // 4/3 = 1.33 -> capped at 1.0

    expect(rate, 1.0); // 100%
  });
}
