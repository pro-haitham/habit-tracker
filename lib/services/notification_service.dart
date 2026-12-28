import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService instance = NotificationService._init();
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  NotificationService._init();

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;

    try {
      tz.initializeTimeZones();
      final dynamic timezone = await FlutterTimezone.getLocalTimezone();
      final String timeZoneName = timezone.toString();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (e) {
      debugPrint('Timezone initialization fallback: $e');
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(settings: initSettings);
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    await initialize();

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      final granted = await androidPlugin.requestNotificationsPermission();
      return granted ?? false;
    }
    return false;
  }

  Future<AndroidScheduleMode> _getScheduleMode() async {
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      final canExact = await androidPlugin.canScheduleExactNotifications();
      if (canExact == true) {
        return AndroidScheduleMode.exactAllowWhileIdle;
      }
    }
    return AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<AndroidScheduleMode> _getAlarmScheduleMode() async {
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      final canExact = await androidPlugin.canScheduleExactNotifications();
      if (canExact == true) {
        return AndroidScheduleMode.alarmClock;
      }
    }
    return AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<int> getPendingAlarmsCount() async {
    if (kIsWeb) return 0;
    try {
      await initialize();
      final pending = await _plugin.pendingNotificationRequests();
      return pending.length;
    } catch (e) {
      debugPrint('Error getting pending alarms count: $e');
      return 0;
    }
  }

  Future<void> scheduleDailyReminder({
    required TimeOfDay time,
    String title = 'Habit Tracker Reminder',
    String body = 'Time to check off your habits for today!',
  }) async {
    if (kIsWeb) return;
    await initialize();

    await _plugin.cancel(id: 0);

    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    const androidDetails = AndroidNotificationDetails(
      'daily_reminders_channel_v3',
      'Daily Reminders',
      channelDescription: 'Daily reminders for habit check-ins',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    try {
      final scheduleMode = await _getScheduleMode();

      await _plugin.zonedSchedule(
        id: 0,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: const NotificationDetails(android: androidDetails),
        androidScheduleMode: scheduleMode,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('scheduleDailyReminder error: $e');
    }
  }

  Future<void> scheduleHabitReminder({
    required int habitId,
    required String habitName,
    required int hour,
    required int minute,
  }) async {
    if (kIsWeb) return;
    await initialize();

    final notifId = habitId.hashCode & 0x7FFFFFFF;
    await cancelHabitReminder(habitId);

    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    const androidDetails = AndroidNotificationDetails(
      'habit_reminders_channel_v3',
      'Habit Reminders',
      channelDescription: 'Daily reminders for specific habits',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    try {
      final scheduleMode = await _getAlarmScheduleMode();

      await _plugin.zonedSchedule(
        id: notifId,
        title: 'Habit Reminder',
        body: 'Time for: $habitName',
        scheduledDate: scheduledDate,
        notificationDetails: const NotificationDetails(android: androidDetails),
        androidScheduleMode: scheduleMode,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('scheduleHabitReminder alarmClock failed, trying inexact fallback: $e');
      try {
        await _plugin.zonedSchedule(
          id: notifId,
          title: 'Habit Reminder',
          body: 'Time for: $habitName',
          scheduledDate: scheduledDate,
          notificationDetails: const NotificationDetails(android: androidDetails),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (err) {
        debugPrint('scheduleHabitReminder fallback failed: $err');
      }
    }
  }

  Future<void> showTestNotification5s() async {
    if (kIsWeb) return;
    await initialize();
    await requestPermission();

    final scheduledDate = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 5));

    const androidDetails = AndroidNotificationDetails(
      'test_reminders_channel',
      'Test Notifications',
      channelDescription: 'Channel for testing habit reminders',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    final scheduleMode = await _getScheduleMode();

    await _plugin.zonedSchedule(
      id: 99999,
      title: 'Habit Tracker Test',
      body: 'Notifications are working perfectly!',
      scheduledDate: scheduledDate,
      notificationDetails: const NotificationDetails(android: androidDetails),
      androidScheduleMode: scheduleMode,
    );
  }

  Future<void> cancelHabitReminder(int habitId) async {
    if (kIsWeb) return;
    await initialize();
    final notifId = habitId.hashCode & 0x7FFFFFFF;
    await _plugin.cancel(id: notifId);
  }

  Future<void> cancelReminders() async {
    if (kIsWeb) return;
    await _plugin.cancelAll();
  }
}
