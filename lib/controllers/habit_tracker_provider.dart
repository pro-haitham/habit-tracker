import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/habit.dart';
import '../models/app_settings.dart';
import '../data/database_helper.dart';
import '../services/notification_service.dart';
import '../services/widget_service.dart';
import '../services/security_service.dart';

class HabitTrackerProvider extends ChangeNotifier {
  DateTime _activeMonth = DateTime(2026, 12);
  bool _showWeek5 = false;
  bool _isLoading = false;
  List<Habit> _habits = [];
  String _currentMonthNotes = '';

  // Settings
  AppThemeMode _themeMode = AppThemeMode.warmBeige;
  MarkStyle _markStyle = MarkStyle.pastelFill;
  WeekPalette _weekPalette = WeekPalette.classic;
  Locale _locale = const Locale('en');
  bool _soundEnabled = false;
  bool _notificationEnabled = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 21, minute: 0);

  // Onboarding & Customization Settings
  bool _hasCompletedOnboarding = false;
  int _firstDayOfWeek = DateTime.saturday; // 6 = Sat, 7 = Sun, 1 = Mon
  int _habitGoalWeeks = 4; // 1, 3, 4, 9

  // App Lock
  bool _appLockEnabled = false;
  String _appLockPinHash = '';
  bool _isAppLocked = false;

  // Undo Delete State
  Habit? _lastDeletedHabit;
  int? _lastDeletedIndex;

  DateTime get activeMonth => _activeMonth;
  bool get showWeek5 => _showWeek5;
  bool get isLoading => _isLoading;
  List<Habit> get habits => _habits;
  String get currentMonthNotes => _currentMonthNotes;

  AppThemeMode get themeMode => _themeMode;
  ThemeColors get themeColors => ThemeColors.get(_themeMode);
  MarkStyle get markStyle => _markStyle;
  WeekPalette get weekPalette => _weekPalette;
  Locale get locale => _locale;
  bool get soundEnabled => _soundEnabled;
  bool get notificationEnabled => _notificationEnabled;
  TimeOfDay get reminderTime => _reminderTime;

  bool get hasCompletedOnboarding => _hasCompletedOnboarding;
  int get firstDayOfWeek => _firstDayOfWeek;
  int get habitGoalWeeks => _habitGoalWeeks;

  bool get appLockEnabled => _appLockEnabled;
  String get appLockPinHash => _appLockPinHash;
  bool get isAppLocked => _isAppLocked;

  String get activeMonthKey {
    return DateFormat('yyyy-MM').format(_activeMonth);
  }

  String get activeMonthDisplay {
    try {
      return DateFormat('MMMM yyyy', _locale.languageCode).format(_activeMonth);
    } catch (_) {
      return DateFormat('MMMM yyyy').format(_activeMonth);
    }
  }

  Map<int, List<Habit>> get weeklyHabits {
    final Map<int, List<Habit>> map = {
      1: [],
      2: [],
      3: [],
      4: [],
      if (_showWeek5) 5: [],
    };

    for (final habit in _habits) {
      if (map.containsKey(habit.weekNumber)) {
        map[habit.weekNumber]!.add(habit);
      }
    }

    for (final key in map.keys) {
      map[key]!.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    }

    return map;
  }

  HabitTrackerProvider() {
    loadSettings();
    loadHabits();
  }

  Future<void> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final themeStr = prefs.getString('theme_mode') ?? AppThemeMode.warmBeige.name;
      final markStr = prefs.getString('mark_style') ?? MarkStyle.pastelFill.name;
      final palStr = prefs.getString('week_palette') ?? WeekPalette.classic.name;
      final langStr = prefs.getString('app_locale') ?? 'en';
      final soundVal = prefs.getBool('sound_enabled') ?? false;
      final notifVal = prefs.getBool('notif_enabled') ?? false;
      final remHour = prefs.getInt('rem_hour') ?? 21;
      final remMin = prefs.getInt('rem_min') ?? 0;

      final onboardingVal = prefs.getBool('has_completed_onboarding') ?? false;
      final firstDayVal = prefs.getInt('first_day_of_week') ?? DateTime.saturday;
      final goalWeeksVal = prefs.getInt('habit_goal_weeks') ?? 4;

      final lockVal = prefs.getBool('app_lock_enabled') ?? false;
      final pinHashVal = prefs.getString('app_lock_pin_hash') ?? '';

      _themeMode = AppThemeMode.values.firstWhere(
        (e) => e.name == themeStr,
        orElse: () => AppThemeMode.warmBeige,
      );
      _markStyle = MarkStyle.values.firstWhere(
        (e) => e.name == markStr,
        orElse: () => MarkStyle.pastelFill,
      );
      _weekPalette = WeekPalette.values.firstWhere(
        (e) => e.name == palStr,
        orElse: () => WeekPalette.classic,
      );
      _locale = Locale(langStr);
      _soundEnabled = soundVal;
      _notificationEnabled = notifVal;
      _reminderTime = TimeOfDay(hour: remHour, minute: remMin);

      _hasCompletedOnboarding = onboardingVal;
      _firstDayOfWeek = firstDayVal;
      _habitGoalWeeks = goalWeeksVal;

      _appLockEnabled = lockVal;
      _appLockPinHash = pinHashVal;
      if (_appLockEnabled && _appLockPinHash.isNotEmpty) {
        _isAppLocked = true;
      }

      try {
        await initializeDateFormatting(_locale.languageCode, null);
      } catch (_) {}
    } catch (e) {
      debugPrint('SharedPreferences load settings error: $e');
    } finally {
      notifyListeners();
    }
  }

  Future<void> loadHabits() async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = DatabaseHelper.instance;
      await db.initializeDefaultHabitsForMonth(activeMonthKey, includeWeek5: _showWeek5);
      _habits = await db.getHabitsForMonth(activeMonthKey);
      _currentMonthNotes = await db.getSetting('notes_$activeMonthKey', defaultValue: '');

      // Sync offline home widget toggles if any were queued while app was closed
      final pendingToggles = await WidgetService.getPendingWidgetToggles();
      if (pendingToggles.isNotEmpty) {
        final now = DateTime.now();
        final dayIndex = now.weekday % 7;

        for (final toggle in pendingToggles) {
          final habitId = (toggle['habitId'] as num?)?.toInt();
          final isCompleted = toggle['completedToday'] == true;

          if (habitId != null) {
            final index = _habits.indexWhere((h) => h.id == habitId);
            if (index != -1) {
              final newCompletions = List<int>.from(_habits[index].completions);
              newCompletions[dayIndex] = isCompleted ? 1 : 0;
              final updated = _habits[index].copyWith(completions: newCompletions);
              _habits[index] = updated;
              await db.updateHabit(updated);
            }
          }
        }
      }

      _syncWidgetData();
      _rescheduleHabitReminders();
    } catch (e, stack) {
      debugPrint('Error loading habits: $e\n$stack');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _rescheduleHabitReminders() {
    for (final h in _habits) {
      if (h.id != null && h.reminderHour != null && h.reminderMinute != null && h.habitName.trim().isNotEmpty) {
        NotificationService.instance.scheduleHabitReminder(
          habitId: h.id!,
          habitName: h.habitName,
          hour: h.reminderHour!,
          minute: h.reminderMinute!,
        );
      }
    }
  }

  Future<void> setMonth(DateTime month) async {
    if (_activeMonth.year == month.year && _activeMonth.month == month.month) return;
    _activeMonth = DateTime(month.year, month.month, 1);
    await loadHabits();
  }

  Future<void> updateHabitName(Habit habit, String newName, {int? reminderHour, int? reminderMinute}) async {
    final updatedHabit = habit.copyWith(
      habitName: newName,
      reminderHour: reminderHour,
      reminderMinute: reminderMinute,
    );
    final index = _habits.indexWhere((h) => h.id == habit.id);
    if (index != -1) {
      _habits[index] = updatedHabit;
      notifyListeners();
      await DatabaseHelper.instance.updateHabit(updatedHabit);
      _syncWidgetData();

      if (updatedHabit.id != null) {
        if (updatedHabit.reminderHour != null && updatedHabit.reminderMinute != null && newName.trim().isNotEmpty) {
          await NotificationService.instance.scheduleHabitReminder(
            habitId: updatedHabit.id!,
            habitName: newName,
            hour: updatedHabit.reminderHour!,
            minute: updatedHabit.reminderMinute!,
          );
        } else if (reminderHour == null && reminderMinute == null) {
          await NotificationService.instance.cancelHabitReminder(updatedHabit.id!);
        }
      }
    }
  }

  Future<void> toggleCompletion(Habit habit, int dayIndex) async {
    final newCompletions = List<int>.from(habit.completions);
    newCompletions[dayIndex] = newCompletions[dayIndex] == 1 ? 0 : 1;

    final updatedHabit = habit.copyWith(completions: newCompletions);
    final index = _habits.indexWhere((h) => h.id == habit.id);
    if (index != -1) {
      _habits[index] = updatedHabit;
      notifyListeners();
      await DatabaseHelper.instance.updateHabit(updatedHabit);
      _syncWidgetData();
    }
  }

  Future<void> toggleSkipped(Habit habit, int dayIndex) async {
    final newCompletions = List<int>.from(habit.completions);
    newCompletions[dayIndex] = newCompletions[dayIndex] == 2 ? 0 : 2;

    final updatedHabit = habit.copyWith(completions: newCompletions);
    final index = _habits.indexWhere((h) => h.id == habit.id);
    if (index != -1) {
      _habits[index] = updatedHabit;
      notifyListeners();
      await DatabaseHelper.instance.updateHabit(updatedHabit);
      _syncWidgetData();
    }
  }

  Future<void> updateWeeklyTarget(Habit habit, int newTarget) async {
    final updatedHabit = habit.copyWith(weeklyTarget: newTarget);
    final index = _habits.indexWhere((h) => h.id == habit.id);
    if (index != -1) {
      _habits[index] = updatedHabit;
      notifyListeners();
      await DatabaseHelper.instance.updateHabit(updatedHabit);
    }
  }

  Future<void> reorderHabits(int weekNumber, int oldIndex, int newIndex) async {
    final weekHabits = weeklyHabits[weekNumber] ?? [];
    if (weekHabits.isEmpty) return;

    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final item = weekHabits.removeAt(oldIndex);
    weekHabits.insert(newIndex, item);

    final List<Habit> updatedList = [];
    for (int i = 0; i < weekHabits.length; i++) {
      final updated = weekHabits[i].copyWith(sortOrder: i);
      updatedList.add(updated);

      final globalIdx = _habits.indexWhere((h) => h.id == updated.id);
      if (globalIdx != -1) {
        _habits[globalIdx] = updated;
      }
    }

    notifyListeners();
    await DatabaseHelper.instance.updateHabitSortOrders(updatedList);
  }

  Future<void> applyTemplate(List<dynamic> items, bool applyToAllWeeks) async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = DatabaseHelper.instance;
      final targetWeeks = applyToAllWeeks ? (_showWeek5 ? [1, 2, 3, 4, 5] : [1, 2, 3, 4]) : [1];

      for (final w in targetWeeks) {
        final existingWeekHabits = _habits.where((h) => h.weekNumber == w).toList();
        final blankHabits = existingWeekHabits.where((h) => h.habitName.trim().isEmpty).toList();

        int itemIndex = 0;
        // 1. Fill/replace existing blank habit rows first
        for (final blankHabit in blankHabits) {
          if (itemIndex < items.length) {
            final item = items[itemIndex];
            final updated = blankHabit.copyWith(
              habitName: _locale.languageCode == 'ar' ? item.nameAr : item.nameEn,
              weeklyTarget: item.weeklyTarget,
            );
            await db.updateHabit(updated);
            itemIndex++;
          }
        }

        // 2. Insert any remaining template items as new rows
        while (itemIndex < items.length) {
          final item = items[itemIndex];
          final nextOrder = existingWeekHabits.isEmpty
              ? 0
              : existingWeekHabits.map((h) => h.sortOrder).fold(0, (maxVal, curr) => curr > maxVal ? curr : maxVal) + 1;

          final newHabit = Habit(
            monthKey: activeMonthKey,
            weekNumber: w,
            habitName: _locale.languageCode == 'ar' ? item.nameAr : item.nameEn,
            sortOrder: nextOrder + itemIndex,
            completions: List.filled(7, 0),
            weeklyTarget: item.weeklyTarget,
          );
          await db.insertHabit(newHabit);
          itemIndex++;
        }
      }

      _habits = await db.getHabitsForMonth(activeMonthKey);
      _syncWidgetData();
      _rescheduleHabitReminders();
    } catch (e) {
      debugPrint('Error applying template: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addHabit(int weekNumber) async {
    final weekHabits = _habits.where((h) => h.weekNumber == weekNumber).toList();
    final nextSortOrder = weekHabits.isEmpty ? 0 : weekHabits.map((h) => h.sortOrder).reduce((a, b) => a > b ? a : b) + 1;

    final newHabit = Habit(
      monthKey: activeMonthKey,
      weekNumber: weekNumber,
      habitName: '',
      sortOrder: nextSortOrder,
      completions: List.filled(7, 0),
      weeklyTarget: 7,
    );

    final id = await DatabaseHelper.instance.insertHabit(newHabit);
    _habits.add(newHabit.copyWith(id: id));
    notifyListeners();
    _syncWidgetData();
  }

  Future<Habit?> deleteHabit(Habit habit) async {
    if (habit.id != null) {
      final index = _habits.indexWhere((h) => h.id == habit.id);
      _lastDeletedHabit = habit;
      _lastDeletedIndex = index != -1 ? index : 0;

      await DatabaseHelper.instance.deleteHabit(habit.id!);
      _habits.removeWhere((h) => h.id == habit.id);

      await _normalizeSortOrdersForWeek(habit.weekNumber);

      await NotificationService.instance.cancelHabitReminder(habit.id!);

      notifyListeners();
      _syncWidgetData();
      return _lastDeletedHabit;
    }
    return null;
  }

  Future<void> undoDelete() async {
    if (_lastDeletedHabit != null) {
      final restored = _lastDeletedHabit!;
      final targetIndex = (_lastDeletedIndex ?? 0).clamp(0, _habits.length);

      final id = await DatabaseHelper.instance.insertHabit(restored);
      final restoredHabitWithId = restored.copyWith(id: id);

      _habits.insert(targetIndex, restoredHabitWithId);
      _lastDeletedHabit = null;
      _lastDeletedIndex = null;

      await _normalizeSortOrdersForWeek(restored.weekNumber);

      if (restoredHabitWithId.id != null &&
          restoredHabitWithId.reminderHour != null &&
          restoredHabitWithId.reminderMinute != null &&
          restoredHabitWithId.habitName.trim().isNotEmpty) {
        await NotificationService.instance.scheduleHabitReminder(
          habitId: restoredHabitWithId.id!,
          habitName: restoredHabitWithId.habitName,
          hour: restoredHabitWithId.reminderHour!,
          minute: restoredHabitWithId.reminderMinute!,
        );
      }

      notifyListeners();
      _syncWidgetData();
    }
  }

  Future<void> _normalizeSortOrdersForWeek(int weekNum) async {
    final weekHabits = _habits.where((h) => h.weekNumber == weekNum).toList();
    final List<Habit> updatedList = [];

    for (int i = 0; i < weekHabits.length; i++) {
      final updated = weekHabits[i].copyWith(sortOrder: i);
      updatedList.add(updated);

      final globalIdx = _habits.indexWhere((h) => h.id == updated.id);
      if (globalIdx != -1) {
        _habits[globalIdx] = updated;
      }
    }

    await DatabaseHelper.instance.updateHabitSortOrders(updatedList);
  }

  Future<void> saveNotes(String notes) async {
    _currentMonthNotes = notes;
    await DatabaseHelper.instance.saveSetting('notes_$activeMonthKey', notes);
    notifyListeners();
  }

  Future<void> copyFromPreviousMonth() async {
    _isLoading = true;
    notifyListeners();

    try {
      await DatabaseHelper.instance.copyHabitsFromPreviousMonth(activeMonthKey, includeWeek5: _showWeek5);
      _habits = await DatabaseHelper.instance.getHabitsForMonth(activeMonthKey);
      _syncWidgetData();
      _rescheduleHabitReminders();
    } catch (e) {
      debugPrint('Error copying from previous month: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> syncWeek1ToAllWeeks() async {
    _isLoading = true;
    notifyListeners();

    try {
      await DatabaseHelper.instance.syncWeek1HabitsToAllWeeks(activeMonthKey, includeWeek5: _showWeek5);
      _habits = await DatabaseHelper.instance.getHabitsForMonth(activeMonthKey);
      _syncWidgetData();
      _rescheduleHabitReminders();
    } catch (e) {
      debugPrint('Error syncing week 1 habits: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> clearCurrentMonth() async {
    _isLoading = true;
    notifyListeners();

    try {
      await DatabaseHelper.instance.clearCurrentMonthCompletions(activeMonthKey);
      _habits = await DatabaseHelper.instance.getHabitsForMonth(activeMonthKey);
      _syncWidgetData();
    } catch (e) {
      debugPrint('Error clearing current month: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleWeek5() async {
    _showWeek5 = !_showWeek5;
    await loadHabits();
  }

  // --- Settings Updating ---

  Future<void> setHasCompletedOnboarding(bool val) async {
    _hasCompletedOnboarding = val;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_completed_onboarding', val);
  }

  Future<void> setFirstDayOfWeek(int day) async {
    _firstDayOfWeek = day;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('first_day_of_week', day);
  }

  Future<void> setHabitGoalWeeks(int weeks) async {
    _habitGoalWeeks = weeks;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('habit_goal_weeks', weeks);
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_mode', mode.name);
  }

  Future<void> setMarkStyle(MarkStyle style) async {
    _markStyle = style;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('mark_style', style.name);
  }

  Future<void> setWeekPalette(WeekPalette palette) async {
    _weekPalette = palette;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('week_palette', palette.name);
  }

  Future<void> setLocale(Locale loc) async {
    _locale = loc;
    try {
      await initializeDateFormatting(loc.languageCode, null);
    } catch (_) {}
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_locale', loc.languageCode);
  }

  Future<void> setSoundEnabled(bool enabled) async {
    _soundEnabled = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sound_enabled', enabled);
  }

  Future<void> setNotificationEnabled(bool enabled) async {
    _notificationEnabled = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_enabled', enabled);

    if (enabled) {
      final granted = await NotificationService.instance.requestPermission();
      if (granted) {
        await NotificationService.instance.scheduleDailyReminder(time: _reminderTime);
      }
    } else {
      await NotificationService.instance.cancelReminders();
    }
  }

  Future<void> setReminderTime(TimeOfDay time) async {
    _reminderTime = time;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('rem_hour', time.hour);
    await prefs.setInt('rem_min', time.minute);

    if (_notificationEnabled) {
      await NotificationService.instance.scheduleDailyReminder(time: time);
    }
  }

  Future<void> setAppLockEnabled(bool enabled, {String? pin}) async {
    _appLockEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();

    if (enabled && pin != null) {
      _appLockPinHash = await SecurityService.hashPin(pin);
      await prefs.setString('app_lock_pin_hash', _appLockPinHash);
    }
    _isAppLocked = false;
    notifyListeners();
    await prefs.setBool('app_lock_enabled', enabled);
  }

  void unlockApp() {
    _isAppLocked = false;
    notifyListeners();
  }

  void lockApp() {
    if (_appLockEnabled && _appLockPinHash.isNotEmpty) {
      _isAppLocked = true;
      notifyListeners();
    }
  }

  void _syncWidgetData() {
    WidgetService.updateTodayWidget(
      allHabits: _habits,
      monthDisplay: activeMonthDisplay,
    );
  }
}
