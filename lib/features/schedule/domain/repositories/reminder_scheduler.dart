import '../entities/scheduled_workout.dart';

/// Abstraction over local notification scheduling so tests can use a fake.
abstract interface class ReminderScheduler {
  /// Initializes the local notification plugin and timezone database.
  Future<void> initialize();

  /// Returns `true` when notification permission is already granted.
  Future<bool> arePermissionsGranted();

  /// Requests OS notification permission and returns whether it was granted.
  Future<bool> requestPermission();

  /// Cancels old reminders and schedules reminders for all planned non-rest
  /// days in [weekPlan] that have a reminder time configured.
  Future<void> rescheduleWeekPlan(Map<int, ScheduledWorkout> weekPlan);

  /// Cancels all scheduled workout reminders.
  Future<void> cancelAll();
}
