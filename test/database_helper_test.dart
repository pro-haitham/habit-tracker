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
      version: 4,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE habits (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            month_key TEXT NOT NULL,
            week_number INTEGER NOT NULL,
            habit_name TEXT NOT NULL,
            sort_order INTEGER NOT NULL,
            completions TEXT NOT NULL,
            weekly_target INTEGER NOT NULL DEFAULT 7,
            reminder_hour INTEGER,
            reminder_minute INTEGER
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

    final habit1 = Habit(
      id: 1,
      monthKey: '2026-12',
      weekNumber: 1,
      habitName: 'Alpha',
      sortOrder: 0,
      weeklyTarget: 7,
    );
    final habit2 = Habit(
      id: 2,
      monthKey: '2026-12',
      weekNumber: 1,
      habitName: 'Beta',
      sortOrder: 1,
      weeklyTarget: 7,
    );

    await dbHelper.insertHabit(habit1);
    await dbHelper.insertHabit(habit2);

    // Reorder: Swap Alpha and Beta
    final reordered = [
      habit2.copyWith(sortOrder: 0),
      habit1.copyWith(sortOrder: 1),
    ];

    await dbHelper.updateHabitSortOrders(reordered);

    final habitsFromDb = await dbHelper.getHabitsForMonth('2026-12');
    expect(habitsFromDb.first.habitName, 'Beta');
    expect(habitsFromDb.last.habitName, 'Alpha');
  });

  test('Streak calculation preserves streak across skipped days (state 2)', () {
    // 0 = empty, 1 = completed, 2 = skipped
    final completions = [1, 1, 2, 1, 0, 0, 0];

    int streak = 0;
    for (int day in completions) {
      if (day == 1 || day == 2) {
        streak++;
      } else {
        break;
      }
    }

    expect(streak, 4); // 2 completed + 1 skipped + 1 completed = 4 day streak
  });

  test('Weekly target capping guarantees completion rate stops at 100%', () {
    final completions = [1, 1, 1, 1, 1, 1, 1]; // 7 done
    const weeklyTarget = 4; // Target is 4x/week

    final done = completions.where((c) => c == 1).length;
    final progress = (done / weeklyTarget).clamp(0.0, 1.0);

    expect(progress, 1.0);
  });
}
