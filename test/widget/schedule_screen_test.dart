import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/history/domain/entities/workout_session_record.dart';
import 'package:form_ai/features/history/presentation/providers/history_providers.dart';
import 'package:form_ai/features/schedule/domain/entities/scheduled_workout.dart';
import 'package:form_ai/features/schedule/domain/repositories/reminder_scheduler.dart';
import 'package:form_ai/features/schedule/domain/repositories/schedule_repository.dart';
import 'package:form_ai/features/schedule/presentation/providers/schedule_providers.dart';
import 'package:form_ai/features/schedule/presentation/screens/schedule_screen.dart';
import 'package:form_ai/features/workout/domain/entities/workout_exercise.dart';
import 'package:material_ui/material_ui.dart';

import 'history_screen_test.dart';

class FakeScheduleRepository implements ScheduleRepository {
  FakeScheduleRepository([Map<int, ScheduledWorkout>? initial])
    : _week = Map.of(initial ?? const {});

  final Map<int, ScheduledWorkout> _week;
  final _controller = StreamController<Map<int, ScheduledWorkout>>.broadcast();

  @override
  Stream<Map<int, ScheduledWorkout>> watchWeekPlan() async* {
    yield Map.unmodifiable(_week);
    yield* _controller.stream;
  }

  @override
  Future<Map<int, ScheduledWorkout>> getWeekPlan() async =>
      Map.unmodifiable(_week);

  @override
  Future<ScheduledWorkout?> getDayPlan(int weekday) async => _week[weekday];

  @override
  Future<void> saveDayPlan(ScheduledWorkout plan) async {
    _week[plan.weekday] = plan;
    _controller.add(Map.unmodifiable(_week));
  }

  @override
  Future<void> clearDayPlan(int weekday) async {
    _week.remove(weekday);
    _controller.add(Map.unmodifiable(_week));
  }

  void dispose() {
    unawaited(_controller.close());
  }
}

class FakeReminderScheduler implements ReminderScheduler {
  FakeReminderScheduler({this.granted = true});

  bool granted;
  int rescheduleCalls = 0;
  int requestPermissionCalls = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> arePermissionsGranted() async => granted;

  @override
  Future<bool> requestPermission() async {
    requestPermissionCalls++;
    return granted;
  }

  @override
  Future<void> rescheduleWeekPlan(Map<int, ScheduledWorkout> weekPlan) async {
    rescheduleCalls++;
  }

  @override
  Future<void> cancelAll() async {}
}

void main() {
  testWidgets(
    'renders 7 day cards, highlights Today, shows tick mark, and edits a day',
    (tester) async {
      final tuesday = DateTime(2026, 12, 22, 15, 0); // Tuesday
      final scheduleRepo = FakeScheduleRepository({
        DateTime.monday: ScheduledWorkout(
          weekday: DateTime.monday,
          type: ScheduledWorkoutType.squat,
          targetValue: 20,
          updatedAt: tuesday,
        ),
        DateTime.tuesday: ScheduledWorkout(
          weekday: DateTime.tuesday,
          type: ScheduledWorkoutType.pushUp,
          targetValue: 15,
          reminderHour: 8,
          reminderMinute: 0,
          updatedAt: tuesday,
        ),
        DateTime.wednesday: ScheduledWorkout(
          weekday: DateTime.wednesday,
          type: ScheduledWorkoutType.rest,
          updatedAt: tuesday,
        ),
      });
      final historyRepo = FakeWorkoutHistoryRepository([
        WorkoutSessionRecord(
          id: 1,
          exercise: WorkoutExercise.pushUp,
          startedAt: DateTime(2026, 12, 22, 8, 5),
          endedAt: DateTime(2026, 12, 22, 8, 10),
          reps: 15,
          plankDuration: Duration.zero,
          sessionDuration: const Duration(minutes: 5),
          synced: false,
          updatedAt: tuesday,
        ),
      ]);
      final reminders = FakeReminderScheduler();

      addTearDown(scheduleRepo.dispose);
      addTearDown(historyRepo.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            scheduleTodayProvider.overrideWithValue(tuesday),
            scheduleRepositoryProvider.overrideWithValue(scheduleRepo),
            workoutHistoryRepositoryProvider.overrideWithValue(historyRepo),
            reminderSchedulerProvider.overrideWithValue(reminders),
          ],
          child: const MaterialApp(home: ScheduleScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Visible week cards & labels.
      expect(find.text('Mon'), findsOneWidget);
      expect(find.text('Tue'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Push-up'), findsOneWidget);
      expect(find.text('Rest day'), findsOneWidget);
      expect(find.byKey(const ValueKey('schedule-completed-2')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('schedule-day-7')),
        200,
      );
      expect(find.text('Sun'), findsOneWidget);
      expect(find.text('Not planned'), findsWidgets);

      // Edit Sunday -> save Plank.
      await tester.tap(find.byKey(const ValueKey('schedule-day-7')));
      await tester.pumpAndSettle();

      expect(find.text('Plan for Sunday'), findsOneWidget);
      await tester.tap(find.text('Plank'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final savedSunday = await scheduleRepo.getDayPlan(DateTime.sunday);
      expect(savedSunday?.type, ScheduledWorkoutType.plank);
      expect(reminders.rescheduleCalls, 1);
    },
  );
}
