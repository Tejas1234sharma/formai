import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/entities/scheduled_workout.dart';
import '../../domain/repositories/reminder_scheduler.dart';

/// [ReminderScheduler] backed by `flutter_local_notifications`.
///
/// Uses `AndroidScheduleMode.inexactAllowWhileIdle` so reminders work reliably
/// without requiring the restricted exact-alarm system permission. Fails
/// gracefully when permission is denied or on unsupported platforms.
class LocalNotificationReminderScheduler implements ReminderScheduler {
  LocalNotificationReminderScheduler({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const int _baseNotificationId = 100;
  static const String _channelId = 'workout_reminders';
  static const String _channelName = 'Workout Reminders';
  static const String _channelDescription =
      'Daily reminders for your scheduled Kinetiq workouts.';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  @override
  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;

    try {
      tz_data.initializeTimeZones();

      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );
      await _plugin.initialize(settings: settings);
      _initialized = true;
    } catch (_) {
      // Fail gracefully when notification channels are unavailable (e.g. tests).
    }
  }

  @override
  Future<bool> arePermissionsGranted() async {
    if (kIsWeb) return false;
    await initialize();
    if (!_initialized) return false;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        return (await android?.areNotificationsEnabled()) ?? false;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        final permissions = await ios?.checkPermissions();
        return permissions?.isEnabled ?? false;
      }
    } catch (_) {
      return false;
    }
    return false;
  }

  @override
  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    await initialize();
    if (!_initialized) return false;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        return (await android?.requestNotificationsPermission()) ?? false;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        return (await ios?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            )) ??
            false;
      }
    } catch (_) {
      return false;
    }
    return false;
  }

  @override
  Future<void> rescheduleWeekPlan(Map<int, ScheduledWorkout> weekPlan) async {
    if (kIsWeb) return;
    await initialize();
    if (!_initialized) return;

    await cancelAll();

    final granted = await arePermissionsGranted();
    if (!granted) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(),
    );

    for (final entry in weekPlan.entries) {
      final plan = entry.value;
      if (!plan.hasReminder) continue;

      final scheduledDate = _nextInstanceOfWeekdayTime(
        weekday: plan.weekday,
        hour: plan.reminderHour!,
        minute: plan.reminderMinute!,
      );
      final target = plan.formattedTarget;
      final body = target.isEmpty
          ? 'Time for ${plan.type.label}!'
          : 'Time for ${plan.type.label} — goal: $target.';

      try {
        await _plugin.zonedSchedule(
          id: _baseNotificationId + plan.weekday,
          title: 'Kinetiq Workout Reminder',
          body: body,
          scheduledDate: scheduledDate,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      } catch (_) {
        // Never break plan saving if scheduling fails on a device.
      }
    }
  }

  @override
  Future<void> cancelAll() async {
    if (kIsWeb || !_initialized) return;
    try {
      for (var weekday = 1; weekday <= 7; weekday++) {
        await _plugin.cancel(id: _baseNotificationId + weekday);
      }
    } catch (_) {
      // Ignore cancellation errors during teardown.
    }
  }

  tz.TZDateTime _nextInstanceOfWeekdayTime({
    required int weekday,
    required int hour,
    required int minute,
  }) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    while (scheduled.weekday != weekday || !scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
