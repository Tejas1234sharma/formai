import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../history/presentation/providers/history_providers.dart';
import '../../data/datasources/local_notification_reminder_scheduler.dart';
import '../../data/repositories/drift_schedule_repository.dart';
import '../../domain/entities/scheduled_workout.dart';
import '../../domain/repositories/reminder_scheduler.dart';
import '../../domain/repositories/schedule_repository.dart';
import '../../domain/usecases/schedule_completion_matcher.dart';

part 'schedule_providers.g.dart';

/// Injectable reference date (override in tests for deterministic behavior).
@riverpod
DateTime scheduleToday(Ref ref) {
  return DateTime.now();
}

/// Repository abstraction backed by the shared Drift [AppDatabase].
@Riverpod(keepAlive: true)
ScheduleRepository scheduleRepository(Ref ref) {
  return DriftScheduleRepository(ref.watch(appDatabaseProvider));
}

/// Injectable local notification scheduler (override with a fake in tests).
@Riverpod(keepAlive: true)
ReminderScheduler reminderScheduler(Ref ref) {
  return LocalNotificationReminderScheduler();
}

/// Live stream of the weekly plan keyed by ISO weekday (`1..7`).
@riverpod
Stream<Map<int, ScheduledWorkout>> weekSchedule(Ref ref) {
  return ref.watch(scheduleRepositoryProvider).watchWeekPlan();
}

/// Today's planned workout, or `null` when today is not planned.
@riverpod
AsyncValue<ScheduledWorkout?> todayPlan(Ref ref) {
  final today = ref.watch(scheduleTodayProvider);
  return ref
      .watch(weekScheduleProvider)
      .whenData((week) => week[today.weekday]);
}

/// Whether today's planned workout has been completed (by local date only).
@riverpod
bool todayCompleted(Ref ref) {
  final today = ref.watch(scheduleTodayProvider);
  final plan = ref.watch(todayPlanProvider).value;
  final sessions = ref.watch(workoutSessionsProvider).value ?? const [];

  return ScheduleCompletionMatcher.isPlanCompletedOnDate(
    plan: plan,
    sessions: sessions,
    date: today,
  );
}

/// Set of ISO weekdays (`1..7`) in the current week whose planned workout is
/// completed.
@riverpod
Set<int> completedWeekdays(Ref ref) {
  final today = ref.watch(scheduleTodayProvider);
  final week = ref.watch(weekScheduleProvider).value ?? const {};
  final sessions = ref.watch(workoutSessionsProvider).value ?? const [];

  return ScheduleCompletionMatcher.completedWeekdaysForCurrentWeek(
    weekPlan: week,
    sessions: sessions,
    referenceDate: today,
  );
}

/// Coordinates saving/clearing day plans and rescheduling reminders.
@riverpod
class ScheduleController extends _$ScheduleController {
  @override
  void build() {}

  Future<void> saveDayPlan(ScheduledWorkout plan) async {
    final repo = ref.read(scheduleRepositoryProvider);
    final scheduler = ref.read(reminderSchedulerProvider);
    await repo.saveDayPlan(plan);
    final updatedWeek = await repo.getWeekPlan();
    await scheduler.rescheduleWeekPlan(updatedWeek);
  }

  Future<void> clearDayPlan(int weekday) async {
    final repo = ref.read(scheduleRepositoryProvider);
    final scheduler = ref.read(reminderSchedulerProvider);
    await repo.clearDayPlan(weekday);
    final updatedWeek = await repo.getWeekPlan();
    await scheduler.rescheduleWeekPlan(updatedWeek);
  }

  Future<bool> hasReminderPermission() {
    return ref.read(reminderSchedulerProvider).arePermissionsGranted();
  }

  Future<bool> requestReminderPermission() {
    return ref.read(reminderSchedulerProvider).requestPermission();
  }
}
