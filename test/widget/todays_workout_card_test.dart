import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/history/domain/entities/workout_session_record.dart';
import 'package:form_ai/features/history/presentation/providers/history_providers.dart';
import 'package:form_ai/features/schedule/domain/entities/scheduled_workout.dart';
import 'package:form_ai/features/schedule/presentation/providers/schedule_providers.dart';
import 'package:form_ai/features/schedule/presentation/widgets/todays_workout_card.dart';
import 'package:form_ai/features/workout/domain/entities/workout_exercise.dart';
import 'package:material_ui/material_ui.dart';

import 'history_screen_test.dart';
import 'schedule_screen_test.dart';

void main() {
  final tuesday = DateTime(2026, 12, 22, 15, 0);

  Widget buildCard({
    required FakeScheduleRepository scheduleRepo,
    required FakeWorkoutHistoryRepository historyRepo,
  }) {
    return ProviderScope(
      overrides: [
        scheduleTodayProvider.overrideWithValue(tuesday),
        scheduleRepositoryProvider.overrideWithValue(scheduleRepo),
        workoutHistoryRepositoryProvider.overrideWithValue(historyRepo),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: Padding(padding: EdgeInsets.all(16), child: TodaysWorkoutCard()),
        ),
      ),
    );
  }

  testWidgets('shows unplanned state with Plan Today button', (tester) async {
    final scheduleRepo = FakeScheduleRepository();
    final historyRepo = FakeWorkoutHistoryRepository();
    addTearDown(scheduleRepo.dispose);
    addTearDown(historyRepo.dispose);

    await tester.pumpWidget(
      buildCard(scheduleRepo: scheduleRepo, historyRepo: historyRepo),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('today-card-unplanned')), findsOneWidget);
    expect(find.text('Not planned yet'), findsOneWidget);
    expect(find.text('Plan Today'), findsOneWidget);
  });

  testWidgets('shows Rest day state when today is a rest day', (tester) async {
    final scheduleRepo = FakeScheduleRepository({
      DateTime.tuesday: ScheduledWorkout(
        weekday: DateTime.tuesday,
        type: ScheduledWorkoutType.rest,
        updatedAt: tuesday,
      ),
    });
    final historyRepo = FakeWorkoutHistoryRepository();
    addTearDown(scheduleRepo.dispose);
    addTearDown(historyRepo.dispose);

    await tester.pumpWidget(
      buildCard(scheduleRepo: scheduleRepo, historyRepo: historyRepo),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('today-card-rest')), findsOneWidget);
    expect(find.text('Rest day'), findsOneWidget);
  });

  testWidgets('shows planned workout state and Start button', (tester) async {
    final scheduleRepo = FakeScheduleRepository({
      DateTime.tuesday: ScheduledWorkout(
        weekday: DateTime.tuesday,
        type: ScheduledWorkoutType.pushUp,
        targetValue: 15,
        reminderHour: 7,
        reminderMinute: 30,
        updatedAt: tuesday,
      ),
    });
    final historyRepo = FakeWorkoutHistoryRepository();
    addTearDown(scheduleRepo.dispose);
    addTearDown(historyRepo.dispose);

    await tester.pumpWidget(
      buildCard(scheduleRepo: scheduleRepo, historyRepo: historyRepo),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('today-card-planned')), findsOneWidget);
    expect(find.text('Push-up'), findsOneWidget);
    expect(find.textContaining('Goal: 15 reps'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
  });

  testWidgets('shows Completed badge when today matches saved history session', (
    tester,
  ) async {
    final scheduleRepo = FakeScheduleRepository({
      DateTime.tuesday: ScheduledWorkout(
        weekday: DateTime.tuesday,
        type: ScheduledWorkoutType.squat,
        targetValue: 20,
        updatedAt: tuesday,
      ),
    });
    final historyRepo = FakeWorkoutHistoryRepository([
      WorkoutSessionRecord(
        id: 1,
        exercise: WorkoutExercise.squat,
        startedAt: DateTime(2026, 12, 22, 8, 0),
        endedAt: DateTime(2026, 12, 22, 8, 5),
        reps: 20,
        plankDuration: Duration.zero,
        sessionDuration: const Duration(minutes: 5),
        synced: false,
        updatedAt: tuesday,
      ),
    ]);
    addTearDown(scheduleRepo.dispose);
    addTearDown(historyRepo.dispose);

    await tester.pumpWidget(
      buildCard(scheduleRepo: scheduleRepo, historyRepo: historyRepo),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('today-card-completed')), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Squat'), findsOneWidget);
  });
}
