import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService instance = NotificationService._init();
  static const MethodChannel _alarmsChannel = MethodChannel('com.habittracker/alarms');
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

    // Clear old legacy zonedSchedule notifications once to migrate cleanly to native AlarmManager
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('Error clearing legacy notifications: $e');
    }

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

  Future<bool> canScheduleExactAlarms() async {
    if (kIsWeb) return true;
    try {
      final bool? canExact = await _alarmsChannel.invokeMethod<bool>('canScheduleExactAlarms');
      return canExact ?? true;
    } catch (e) {
      debugPrint('Error checking exact alarm permission: $e');
      return true;
    }
  }

  Future<void> openExactAlarmSettings() async {
    if (kIsWeb) return;
    try {
      await _alarmsChannel.invokeMethod('openExactAlarmSettings');
    } catch (e) {
      debugPrint('Error opening exact alarm settings: $e');
    }
  }

  Future<int> getPendingAlarmsCount() async {
    if (kIsWeb) return 0;
    try {
      final String? jsonStr = await _alarmsChannel.invokeMethod<String>('getScheduledAlarms');
      if (jsonStr == null || jsonStr.isEmpty) return 0;
      final List<dynamic> list = jsonDecode(jsonStr);
      return list.length;
    } catch (e) {
      debugPrint('Error getting pending alarms count: $e');
      return 0;
    }
  }

  Future<List<Map<String, dynamic>>> getScheduledAlarmsSummary() async {
    if (kIsWeb) return [];
    try {
      final String? jsonStr = await _alarmsChannel.invokeMethod<String>('getScheduledAlarms');
      if (jsonStr == null || jsonStr.isEmpty) return [];
      final List<dynamic> list = jsonDecode(jsonStr);
      return list.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    } catch (e) {
      debugPrint('Error getting scheduled alarms summary: $e');
      return [];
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
      await _plugin.zonedSchedule(
        id: 0,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: const NotificationDetails(android: androidDetails),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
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
    if (kIsWeb || habitName.trim().isEmpty) return;
    await initialize();
    await requestPermission();

    try {
      await _alarmsChannel.invokeMethod('scheduleAlarm', {
        'id': habitId,
        'title': habitName.trim(),
        'hour': hour,
        'minute': minute,
      });
    } catch (e) {
      debugPrint('scheduleHabitReminder native AlarmManager error: $e');
    }
  }

  Future<void> showTestNotification5s() async {
    if (kIsWeb) return;
    await initialize();
    await requestPermission();

    try {
      await _alarmsChannel.invokeMethod('scheduleTestAlarm5s');
    } catch (e) {
      debugPrint('showTestNotification5s native AlarmManager error: $e');
    }
  }

  Future<void> cancelHabitReminder(int habitId) async {
    if (kIsWeb) return;
    try {
      await _alarmsChannel.invokeMethod('cancelAlarm', {
        'id': habitId,
      });
    } catch (e) {
      debugPrint('cancelHabitReminder native AlarmManager error: $e');
    }
  }

  Future<void> cancelReminders() async {
    if (kIsWeb) return;
    await _plugin.cancelAll();
  }
}
