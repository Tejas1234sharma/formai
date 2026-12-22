import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/history/presentation/providers/history_providers.dart';
import 'package:form_ai/features/profile/domain/entities/user_profile.dart';
import 'package:form_ai/features/profile/domain/repositories/profile_repository.dart';
import 'package:form_ai/features/profile/presentation/providers/profile_providers.dart';
import 'package:form_ai/features/profile/presentation/screens/profile_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'history_screen_test.dart';

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository([this._profile]);

  UserProfile? _profile;
  final _controller = StreamController<UserProfile?>.broadcast();

  @override
  Stream<UserProfile?> watchProfile() async* {
    yield _profile;
    yield* _controller.stream;
  }

  @override
  Future<UserProfile?> getProfile() async => _profile;

  @override
  Future<void> saveProfile(UserProfile profile) async {
    _profile = profile;
    _controller.add(_profile);
  }

  void dispose() {
    unawaited(_controller.close());
  }
}

void main() {
  testWidgets('validates profile fields, saves profile, and shows BMI', (
    tester,
  ) async {
    final repo = FakeProfileRepository();
    final historyRepo = FakeWorkoutHistoryRepository();
    addTearDown(repo.dispose);
    addTearDown(historyRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileRepositoryProvider.overrideWithValue(repo),
          workoutHistoryRepositoryProvider.overrideWithValue(historyRepo),
        ],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('profile-best-streak-card')),
      findsOneWidget,
    );

    // Enter invalid values first.
    await tester.enterText(
      find.byKey(const ValueKey('profile-age-field')),
      '5',
    );
    await tester.enterText(
      find.byKey(const ValueKey('profile-height-field')),
      '90',
    );
    await tester.enterText(
      find.byKey(const ValueKey('profile-weight-field')),
      '350',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('profile-save-button')),
    );
    await tester.tap(find.byKey(const ValueKey('profile-save-button')));
    await tester.pumpAndSettle();

    expect(find.text('Please enter your name.'), findsOneWidget);
    expect(find.text('Age must be between 10 and 100 years.'), findsOneWidget);
    expect(
      find.text('Height must be between 100 and 250 cm.'),
      findsOneWidget,
    );
    expect(find.text('Weight must be between 30 and 300 kg.'), findsOneWidget);
    expect(await repo.getProfile(), isNull);

    // Enter valid values and save.
    await tester.enterText(
      find.byKey(const ValueKey('profile-name-field')),
      'Riya',
    );
    await tester.enterText(
      find.byKey(const ValueKey('profile-age-field')),
      '24',
    );
    await tester.enterText(
      find.byKey(const ValueKey('profile-height-field')),
      '170',
    );
    await tester.enterText(
      find.byKey(const ValueKey('profile-weight-field')),
      '65',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('profile-goal-buildMuscle')),
    );
    await tester.tap(find.byKey(const ValueKey('profile-goal-buildMuscle')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const ValueKey('profile-save-button')),
    );
    await tester.tap(find.byKey(const ValueKey('profile-save-button')));
    await tester.pumpAndSettle();

    final saved = await repo.getProfile();
    expect(saved, isNotNull);
    expect(saved!.name, 'Riya');
    expect(saved.age, 24);
    expect(saved.heightCm, 170);
    expect(saved.weightKg, 65);
    expect(saved.goal, FitnessGoal.buildMuscle);

    // Scroll back up to verify BMI card shows 65 / 1.7^2 = 22.5 (Normal).
    await tester.ensureVisible(find.byKey(const ValueKey('profile-bmi-card')));
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('profile-bmi-value'))).data,
      '22.5',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('profile-bmi-category')))
          .data,
      'Normal',
    );
  });
}
