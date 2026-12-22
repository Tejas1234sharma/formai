import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/app/app.dart';
import 'package:form_ai/features/history/presentation/providers/history_providers.dart';
import 'package:form_ai/features/schedule/presentation/providers/schedule_providers.dart';

import 'widget/history_screen_test.dart';
import 'widget/schedule_screen_test.dart';

void main() {
  testWidgets('FormAiApp boots to Workout home screen with exercise library', (
    tester,
  ) async {
    final historyRepo = FakeWorkoutHistoryRepository();
    final scheduleRepo = FakeScheduleRepository();
    addTearDown(historyRepo.dispose);
    addTearDown(scheduleRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          workoutHistoryRepositoryProvider.overrideWithValue(historyRepo),
          scheduleRepositoryProvider.overrideWithValue(scheduleRepo),
          reminderSchedulerProvider.overrideWithValue(FakeReminderScheduler()),
        ],
        child: const FormAiApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('FormAI'), findsOneWidget);
    expect(find.text('Exercise Library'), findsOneWidget);
    expect(find.text('Squat'), findsOneWidget);
    expect(find.text('Push-up'), findsOneWidget);
    expect(find.text('Workout'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Plank'), 200);
    expect(find.text('Plank'), findsOneWidget);
  });
}
