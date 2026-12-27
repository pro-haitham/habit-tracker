import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:habittracker/data/database_helper.dart';
import 'package:habittracker/controllers/habit_tracker_provider.dart';
import 'package:habittracker/models/app_settings.dart';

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

  test('SharedPreferences Settings persistence survives a fresh provider reload', () async {
    final provider1 = HabitTrackerProvider();
    await provider1.loadSettings();

    // Change settings
    await provider1.setThemeMode(AppThemeMode.sagePaper);
    await provider1.setWeekPalette(WeekPalette.earthTones);
    await provider1.setMarkStyle(MarkStyle.handDrawnCheck);
    await provider1.setLocale(const Locale('ar'));
    await provider1.setSoundEnabled(true);
    await provider1.setReminderTime(const TimeOfDay(hour: 22, minute: 30));

    // Create fresh provider simulating app restart
    final provider2 = HabitTrackerProvider();
    await provider2.loadSettings();

    expect(provider2.themeMode, AppThemeMode.sagePaper);
    expect(provider2.weekPalette, WeekPalette.earthTones);
    expect(provider2.markStyle, MarkStyle.handDrawnCheck);
    expect(provider2.locale.languageCode, 'ar');
    expect(provider2.soundEnabled, isTrue);
    expect(provider2.reminderTime.hour, 22);
    expect(provider2.reminderTime.minute, 30);
  });
}
