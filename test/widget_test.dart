import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/app/app.dart';

void main() {
  testWidgets('FormAiApp boots to Workout home screen with exercise library', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: FormAiApp()));
    await tester.pumpAndSettle();

    expect(find.text('FormAI'), findsOneWidget);
    expect(find.text('Exercise Library'), findsOneWidget);
    expect(find.text('Squat'), findsOneWidget);
    expect(find.text('Push-up'), findsOneWidget);
    expect(find.text('Plank'), findsOneWidget);
    expect(find.text('Workout'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}
