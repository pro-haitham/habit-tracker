import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/habit.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  // In-memory store for Web platform or fallback
  final List<Habit> _webStore = [];
  final Map<String, String> _webSettings = {};
  int _webIdCounter = 1;

  DatabaseHelper._init();

  Future<Database?> get database async {
    if (kIsWeb) return null;
    if (_database != null) return _database!;
    try {
      _database = await _initDB('habittracker.db');
      return _database!;
    } catch (e) {
      debugPrint('Database init exception: $e');
      return null;
    }
  }

  // Allow setting database instance directly (useful for ffi testing)
  static void setTestDatabase(Database db) {
    _database = db;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 4,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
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

    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS settings (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''');
    }
    if (oldVersion < 3) {
      try {
        await db.execute('ALTER TABLE habits ADD COLUMN weekly_target INTEGER NOT NULL DEFAULT 7');
      } catch (_) {}
    }
    if (oldVersion < 4) {
      try {
        await db.execute('ALTER TABLE habits ADD COLUMN reminder_hour INTEGER');
        await db.execute('ALTER TABLE habits ADD COLUMN reminder_minute INTEGER');
      } catch (_) {}
    }
  }

  // --- Habit CRUD Operations ---

  Future<List<Habit>> getHabitsForMonth(String monthKey) async {
    if (kIsWeb || _database == null) {
      final list = _webStore.where((h) => h.monthKey == monthKey).toList();
      list.sort((a, b) {
        final w = a.weekNumber.compareTo(b.weekNumber);
        if (w != 0) return w;
        return a.sortOrder.compareTo(b.sortOrder);
      });
      return list;
    }

    final db = await database;
    if (db == null) {
      final list = _webStore.where((h) => h.monthKey == monthKey).toList();
      list.sort((a, b) {
        final w = a.weekNumber.compareTo(b.weekNumber);
        if (w != 0) return w;
        return a.sortOrder.compareTo(b.sortOrder);
      });
      return list;
    }

    final maps = await db.query(
      'habits',
      where: 'month_key = ?',
      whereArgs: [monthKey],
      orderBy: 'week_number ASC, sort_order ASC',
    );

    return maps.map((map) => Habit.fromMap(map)).toList();
  }

  Future<int> insertHabit(Habit habit) async {
    if (kIsWeb || _database == null) {
      final id = habit.id ?? _webIdCounter++;
      final newHabit = habit.copyWith(id: id);
      _webStore.add(newHabit);
      return id;
    }

    final db = await database;
    if (db == null) {
      final id = habit.id ?? _webIdCounter++;
      final newHabit = habit.copyWith(id: id);
      _webStore.add(newHabit);
      return id;
    }

    return await db.insert('habits', habit.toMap());
  }

  Future<int> updateHabit(Habit habit) async {
    if (kIsWeb || _database == null) {
      final index = _webStore.indexWhere((h) => h.id == habit.id);
      if (index != -1) {
        _webStore[index] = habit;
      }
      return 1;
    }

    final db = await database;
    if (db == null) {
      final index = _webStore.indexWhere((h) => h.id == habit.id);
      if (index != -1) {
        _webStore[index] = habit;
      }
      return 1;
    }

    return await db.update(
      'habits',
      habit.toMap(),
      where: 'id = ?',
      whereArgs: [habit.id],
    );
  }

  Future<int> deleteHabit(int id) async {
    if (kIsWeb || _database == null) {
      _webStore.removeWhere((h) => h.id == id);
      return 1;
    }

    final db = await database;
    if (db == null) {
      _webStore.removeWhere((h) => h.id == id);
      return 1;
    }

    return await db.delete(
      'habits',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> initializeDefaultHabitsForMonth(String monthKey, {bool includeWeek5 = false}) async {
    final habits = await getHabitsForMonth(monthKey);
    if (habits.isNotEmpty) return;

    // Blank month initialized -> set updatedAt to epoch 1970 so remote populated months always win LWW
    await saveSetting('updatedAt_$monthKey', '1970-01-01T00:00:00.000Z');

    final maxWeek = includeWeek5 ? 5 : 4;
    final db = await database;

    if (db == null || kIsWeb) {
      for (int week = 1; week <= maxWeek; week++) {
        for (int row = 0; row < 3; row++) {
          final habit = Habit(
            monthKey: monthKey,
            weekNumber: week,
            habitName: '',
            sortOrder: row,
            completions: List.filled(7, 0),
            weeklyTarget: 7,
          );
          await insertHabit(habit);
        }
      }
      return;
    }

    final batch = db.batch();
    for (int week = 1; week <= maxWeek; week++) {
      for (int row = 0; row < 3; row++) {
        final habit = Habit(
          monthKey: monthKey,
          weekNumber: week,
          habitName: '',
          sortOrder: row,
          completions: List.filled(7, 0),
          weeklyTarget: 7,
        );
        batch.insert('habits', habit.toMap());
      }
    }

    await batch.commit(noResult: true);
  }

  Future<String> _getPreviousMonthKey(String currentMonthKey) async {
    final parts = currentMonthKey.split('-');
    if (parts.length != 2) return currentMonthKey;
    int year = int.parse(parts[0]);
    int month = int.parse(parts[1]);

    if (month == 1) {
      month = 12;
      year -= 1;
    } else {
      month -= 1;
    }

    final mm = month.toString().padLeft(2, '0');
    return '$year-$mm';
  }

  Future<void> copyHabitsFromPreviousMonth(String currentMonthKey, {bool includeWeek5 = false}) async {
    final prevMonthKey = await _getPreviousMonthKey(currentMonthKey);
    final prevHabits = await getHabitsForMonth(prevMonthKey);
    if (prevHabits.isEmpty) return;

    if (kIsWeb || _database == null) {
      _webStore.removeWhere((h) => h.monthKey == currentMonthKey);
      for (final h in prevHabits) {
        if (!includeWeek5 && h.weekNumber > 4) continue;
        final newHabit = Habit(
          monthKey: currentMonthKey,
          weekNumber: h.weekNumber,
          habitName: h.habitName,
          sortOrder: h.sortOrder,
          completions: List.filled(7, 0),
          weeklyTarget: h.weeklyTarget,
          reminderHour: h.reminderHour,
          reminderMinute: h.reminderMinute,
        );
        await insertHabit(newHabit);
      }
      return;
    }

    final db = await database;
    await db?.delete('habits', where: 'month_key = ?', whereArgs: [currentMonthKey]);

    final batch = db!.batch();
    for (final h in prevHabits) {
      if (!includeWeek5 && h.weekNumber > 4) continue;
      final newHabit = Habit(
        monthKey: currentMonthKey,
        weekNumber: h.weekNumber,
        habitName: h.habitName,
        sortOrder: h.sortOrder,
        completions: List.filled(7, 0),
        weeklyTarget: h.weeklyTarget,
        reminderHour: h.reminderHour,
        reminderMinute: h.reminderMinute,
      );
      batch.insert('habits', newHabit.toMap());
    }
    await batch.commit(noResult: true);
  }

  Future<void> syncWeek1HabitsToAllWeeks(String monthKey, {bool includeWeek5 = false}) async {
    final allHabits = await getHabitsForMonth(monthKey);
    final week1Habits = allHabits.where((h) => h.weekNumber == 1).toList();
    if (week1Habits.isEmpty) return;

    if (kIsWeb || _database == null) {
      _webStore.removeWhere((h) => h.monthKey == monthKey && h.weekNumber > 1);
      final maxWeek = includeWeek5 ? 5 : 4;
      for (int w = 2; w <= maxWeek; w++) {
        for (final w1Habit in week1Habits) {
          final newHabit = Habit(
            monthKey: monthKey,
            weekNumber: w,
            habitName: w1Habit.habitName,
            sortOrder: w1Habit.sortOrder,
            completions: List.filled(7, 0),
            weeklyTarget: w1Habit.weeklyTarget,
            reminderHour: w1Habit.reminderHour,
            reminderMinute: w1Habit.reminderMinute,
          );
          await insertHabit(newHabit);
        }
      }
      return;
    }

    final db = await database;
    await db?.delete(
      'habits',
      where: 'month_key = ? AND week_number > 1',
      whereArgs: [monthKey],
    );

    final maxWeek = includeWeek5 ? 5 : 4;
    final batch = db!.batch();

    for (int w = 2; w <= maxWeek; w++) {
      for (final w1Habit in week1Habits) {
        final newHabit = Habit(
          monthKey: monthKey,
          weekNumber: w,
          habitName: w1Habit.habitName,
          sortOrder: w1Habit.sortOrder,
          completions: List.filled(7, 0),
          weeklyTarget: w1Habit.weeklyTarget,
          reminderHour: w1Habit.reminderHour,
          reminderMinute: w1Habit.reminderMinute,
        );
        batch.insert('habits', newHabit.toMap());
      }
    }

    await batch.commit(noResult: true);
  }

  Future<void> clearCurrentMonthCompletions(String monthKey) async {
    final habits = await getHabitsForMonth(monthKey);
    for (final h in habits) {
      final updated = h.copyWith(completions: List.filled(7, 0));
      await updateHabit(updated);
    }
  }

  Future<void> updateHabitSortOrders(List<Habit> habits) async {
    if (kIsWeb || _database == null) {
      for (final h in habits) {
        final idx = _webStore.indexWhere((item) => item.id == h.id);
        if (idx != -1) {
          _webStore[idx] = h;
        }
      }
      return;
    }

    final db = await database;
    if (db == null) return;

    final batch = db.batch();
    for (final h in habits) {
      batch.update(
        'habits',
        {'sort_order': h.sortOrder},
        where: 'id = ?',
        whereArgs: [h.id],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> clearAllHabitsForMonth(String monthKey) async {
    if (kIsWeb || _database == null) {
      _webStore.removeWhere((h) => h.monthKey == monthKey);
    } else {
      final db = await database;
      await db?.delete('habits', where: 'month_key = ?', whereArgs: [monthKey]);
    }
  }

  // --- Settings & Notes KV Operations ---

  Future<String> getSetting(String key, {String defaultValue = ''}) async {
    if (kIsWeb || _database == null) {
      return _webSettings[key] ?? defaultValue;
    }

    final db = await database;
    if (db == null) return _webSettings[key] ?? defaultValue;

    final maps = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
    );

    if (maps.isNotEmpty) {
      return maps.first['value'] as String? ?? defaultValue;
    }
    return defaultValue;
  }

  Future<void> saveSetting(String key, String value) async {
    if (kIsWeb || _database == null) {
      _webSettings[key] = value;
      return;
    }

    final db = await database;
    if (db == null) {
      _webSettings[key] = value;
      return;
    }

    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Habit>> getAllHabitsInDatabase() async {
    if (kIsWeb || _database == null) {
      return List.from(_webStore);
    }
    final db = await database;
    if (db == null) return List.from(_webStore);

    final maps = await db.query('habits');
    return maps.map((m) => Habit.fromMap(m)).toList();
  }

  Future<Map<String, String>> getAllSettingsInDatabase() async {
    if (kIsWeb || _database == null) {
      return Map.from(_webSettings);
    }
    final db = await database;
    if (db == null) return Map.from(_webSettings);

    final maps = await db.query('settings');
    final Map<String, String> res = {};
    for (final m in maps) {
      res[m['key'] as String] = m['value'] as String;
    }
    return res;
  }

  Future<void> replaceAllData({
    required List<Habit> habits,
    required Map<String, String> settings,
  }) async {
    if (kIsWeb || _database == null) {
      _webStore.clear();
      _webStore.addAll(habits);
      _webSettings.clear();
      _webSettings.addAll(settings);
      return;
    }

    final db = await database;
    if (db == null) {
      _webStore.clear();
      _webStore.addAll(habits);
      _webSettings.clear();
      _webSettings.addAll(settings);
      return;
    }

    await db.transaction((txn) async {
      await txn.delete('habits');
      await txn.delete('settings');

      for (final h in habits) {
        await txn.insert('habits', h.toMap());
      }
      for (final entry in settings.entries) {
        await txn.insert('settings', {'key': entry.key, 'value': entry.value});
      }
    });
  }
}
