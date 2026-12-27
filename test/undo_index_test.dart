import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:habittracker/data/database_helper.dart';
import 'package:habittracker/controllers/habit_tracker_provider.dart';
import 'package:habittracker/models/habit.dart';

void main() {
  late Database db;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});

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

  test('Deleting habit at index 1 and calling undo restores it to index 1', () async {
    // Create 3 specific habits in week 1
    final h0 = Habit(monthKey: '2026-12', weekNumber: 1, habitName: 'Habit 0', sortOrder: 0);
    final h1 = Habit(monthKey: '2026-12', weekNumber: 1, habitName: 'Habit 1 (Target)', sortOrder: 1);
    final h2 = Habit(monthKey: '2026-12', weekNumber: 1, habitName: 'Habit 2', sortOrder: 2);

    await DatabaseHelper.instance.insertHabit(h0);
    final id1 = await DatabaseHelper.instance.insertHabit(h1);
    await DatabaseHelper.instance.insertHabit(h2);

    final provider = HabitTrackerProvider();
    await provider.loadHabits();

    final targetHabit = provider.habits.firstWhere((h) => h.id == id1);

    // Delete Habit 1
    await provider.deleteHabit(targetHabit);

    expect(provider.habits.any((h) => h.habitName == 'Habit 1 (Target)'), isFalse);

    // Undo delete
    await provider.undoDelete();

    final week1Habits = provider.weeklyHabits[1]!;

    // Assert restored position is index 1
    expect(week1Habits[1].habitName, 'Habit 1 (Target)');
  });
}
