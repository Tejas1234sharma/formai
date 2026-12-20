import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/app/app.dart';

void main() {
  testWidgets('FormAiApp boots to Workout shell tab', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: FormAiApp()));
    await tester.pumpAndSettle();

    expect(find.text('Workout — not implemented yet'), findsOneWidget);
    expect(find.text('Workout'), findsWidgets);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}
