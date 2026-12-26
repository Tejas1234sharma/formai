import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/history/domain/entities/workout_session_record.dart';
import 'package:form_ai/features/history/domain/repositories/workout_history_repository.dart';
import 'package:form_ai/features/history/presentation/providers/history_providers.dart';
import 'package:form_ai/features/history/presentation/screens/history_screen.dart';
import 'package:form_ai/features/workout/domain/entities/workout_exercise.dart';
import 'package:material_ui/material_ui.dart';

class FakeWorkoutHistoryRepository implements WorkoutHistoryRepository {
  FakeWorkoutHistoryRepository([List<WorkoutSessionRecord>? initial])
    : _sessions = List.of(initial ?? const []);

  final List<WorkoutSessionRecord> _sessions;
  final _controller = StreamController<List<WorkoutSessionRecord>>.broadcast();
  final List<int> deletedIds = [];

  @override
  Future<int> saveSession(NewWorkoutSession session) async {
    final nextId = _sessions.length + 1;
    final record = WorkoutSessionRecord(
      id: nextId,
      exercise: session.exercise,
      startedAt: session.startedAt,
      endedAt: session.endedAt,
      reps: session.reps,
      plankDuration: session.plankDuration,
      sessionDuration: session.sessionDuration,
      caloriesBurned: session.caloriesBurned,
      caloriesEstimated: session.caloriesEstimated,
      synced: false,
      updatedAt: session.endedAt,
    );
    _sessions.insert(0, record);
    _controller.add(List.unmodifiable(_sessions));
    return nextId;
  }

  @override
  Stream<List<WorkoutSessionRecord>> watchSessions() async* {
    yield List.unmodifiable(_sessions);
    yield* _controller.stream;
  }

  @override
  Future<List<WorkoutSessionRecord>> getSessions() async {
    return List.unmodifiable(_sessions);
  }

  @override
  Future<void> deleteSession(int id) async {
    deletedIds.add(id);
    _sessions.removeWhere((s) => s.id == id);
    _controller.add(List.unmodifiable(_sessions));
  }

  void dispose() {
    unawaited(_controller.close());
  }
}

void main() {
  Widget buildApp(WorkoutHistoryRepository repo) {
    return ProviderScope(
      overrides: [workoutHistoryRepositoryProvider.overrideWithValue(repo)],
      child: const MaterialApp(home: HistoryScreen()),
    );
  }

  testWidgets('renders empty state when no workouts are saved', (tester) async {
    final repo = FakeWorkoutHistoryRepository();
    addTearDown(repo.dispose);

    await tester.pumpWidget(buildApp(repo));
    await tester.pumpAndSettle();

    expect(find.text('No workouts yet'), findsOneWidget);
  });

  testWidgets(
    'renders summary totals, weekly chart, and day-grouped sessions',
    (tester) async {
      final now = DateTime.now();
      final todayMorning = DateTime(now.year, now.month, now.day, 8, 30);
      final yesterday = DateTime(now.year, now.month, now.day - 1, 18, 0);

      final repo = FakeWorkoutHistoryRepository([
        WorkoutSessionRecord(
          id: 1,
          exercise: WorkoutExercise.squat,
          startedAt: todayMorning,
          endedAt: todayMorning.add(const Duration(minutes: 4)),
          reps: 15,
          plankDuration: Duration.zero,
          sessionDuration: const Duration(minutes: 4),
          caloriesBurned: 24.0,
          caloriesEstimated: false,
          synced: false,
          updatedAt: todayMorning,
        ),
        WorkoutSessionRecord(
          id: 2,
          exercise: WorkoutExercise.plank,
          startedAt: todayMorning.add(const Duration(minutes: 10)),
          endedAt: todayMorning.add(const Duration(minutes: 11)),
          reps: 0,
          plankDuration: const Duration(seconds: 45),
          sessionDuration: const Duration(minutes: 1),
          caloriesBurned: 2.9,
          caloriesEstimated: true,
          synced: false,
          updatedAt: todayMorning,
        ),
        WorkoutSessionRecord(
          id: 3,
          exercise: WorkoutExercise.pushUp,
          startedAt: yesterday,
          endedAt: yesterday.add(const Duration(minutes: 3)),
          reps: 20,
          plankDuration: Duration.zero,
          sessionDuration: const Duration(minutes: 3),
          caloriesBurned: null,
          synced: false,
          updatedAt: yesterday,
        ),
      ]);
      addTearDown(repo.dispose);

      await tester.pumpWidget(buildApp(repo));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('history-total-workouts')))
            .data,
        '3',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('history-total-reps')))
            .data,
        '35',
      );
      expect(find.text('Last 7 days'), findsOneWidget);
      expect(find.byType(BarChart), findsWidgets);
      expect(find.text('Calories this week'), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('history-weekly-calories')))
            .data,
        '~27 kcal',
      );
      expect(find.byKey(const ValueKey('streak-badge')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('history-monthly-chart')),
        200,
      );
      expect(find.text('Last 4 weeks'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('history-personal-bests')),
        200,
      );
      expect(find.text('Personal Bests'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('pb-squats'))).data,
        '15',
      );
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('pb-pushups'))).data,
        '20',
      );
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('pb-plank'))).data,
        '00:45',
      );
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('pb-lunges'))).data,
        '-',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('pb-jumping-jacks')))
            .data,
        '-',
      );
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('pb-high-knees'))).data,
        '-',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('pb-mountain-climbers')))
            .data,
        '-',
      );

      await tester.scrollUntilVisible(find.text('Today'), 200);
      await tester.pumpAndSettle();
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Squat'), findsOneWidget);
      expect(find.text('15 reps'), findsOneWidget);
      expect(find.textContaining('24 kcal'), findsOneWidget);
      expect(find.text('Plank'), findsOneWidget);
      expect(find.text('00:45 hold'), findsOneWidget);
      expect(find.textContaining('~2.9 kcal'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Yesterday'), 200);
      await tester.pumpAndSettle();
      expect(find.text('Yesterday'), findsOneWidget);
      expect(find.text('Push-up'), findsOneWidget);
      expect(find.text('20 reps'), findsOneWidget);
      expect(find.textContaining('Session 03:00 · -'), findsOneWidget);
    },
  );

  testWidgets('deletes a session when delete icon is tapped', (tester) async {
    final now = DateTime.now();
    final repo = FakeWorkoutHistoryRepository([
      WorkoutSessionRecord(
        id: 42,
        exercise: WorkoutExercise.squat,
        startedAt: now,
        endedAt: now.add(const Duration(minutes: 2)),
        reps: 10,
        plankDuration: Duration.zero,
        sessionDuration: const Duration(minutes: 2),
        synced: false,
        updatedAt: now,
      ),
    ]);
    addTearDown(repo.dispose);

    await tester.pumpWidget(buildApp(repo));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Squat'), 200);
    await tester.pumpAndSettle();
    expect(find.text('Squat'), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('Delete session'));
    await tester.tap(find.byTooltip('Delete session'));
    await tester.pumpAndSettle();

    expect(repo.deletedIds, [42]);
    expect(find.text('No workouts yet'), findsOneWidget);
  });
}
