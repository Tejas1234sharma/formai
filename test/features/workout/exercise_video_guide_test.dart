import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/core/theme/app_theme.dart';
import 'package:form_ai/data/exercise_videos.dart';
import 'package:form_ai/features/history/presentation/providers/history_providers.dart';
import 'package:form_ai/features/profile/presentation/providers/profile_providers.dart';
import 'package:form_ai/features/workout/data/datasources/static_exercise_catalog.dart';
import 'package:form_ai/features/workout/domain/entities/workout_exercise.dart';
import 'package:form_ai/features/workout/presentation/providers/exercise_catalog_provider.dart';
import 'package:form_ai/features/workout/presentation/providers/voice_coaching_controller.dart';
import 'package:form_ai/features/workout/presentation/screens/guided_exercise_timer_screen.dart';
import 'package:form_ai/features/workout/presentation/widgets/exercise_video_card.dart';
import 'package:form_ai/features/workout/presentation/widgets/pose_setup_tutorial.dart';
import 'package:material_ui/material_ui.dart';

import '../../widget/history_screen_test.dart';
import '../../widget/profile_screen_test.dart';
import 'voice_coaching_policy_test.dart';

void main() {
  group('exercise_videos registry integrity', () {
    test('all kExerciseVideos keys match real catalog IDs and cover all 36 exercises', () {
      final catalogIds = kDefaultExerciseCatalog.map((e) => e.id).toSet();
      final videoKeys = kExerciseVideos.keys.toSet();

      for (final key in videoKeys) {
        expect(
          catalogIds.contains(key),
          isTrue,
          reason: 'Unknown exerciseId in kExerciseVideos: "$key"',
        );
      }
      expect(videoKeys, catalogIds);
      expect(videoKeys.length, 36);
    });

    test('all kExerciseVideoThumbnails keys match real catalog IDs', () {
      final catalogIds = kDefaultExerciseCatalog.map((e) => e.id).toSet();
      for (final key in kExerciseVideoThumbnails.keys) {
        expect(
          catalogIds.contains(key),
          isTrue,
          reason: 'Unknown exerciseId in kExerciseVideoThumbnails: "$key"',
        );
      }
    });

    test('all bundled asset videos and thumbnails exist on disk and are non-empty', () {
      for (final entry in kExerciseVideos.entries) {
        final path = entry.value;
        if (path != null && path.startsWith('assets/')) {
          final file = File(path);
          expect(
            file.existsSync(),
            isTrue,
            reason: 'Missing asset video for ${entry.key}: $path',
          );
          expect(
            file.lengthSync(),
            greaterThan(1024),
            reason: 'Asset video looks empty for ${entry.key}: $path',
          );
        }
      }
      for (final entry in kExerciseVideoThumbnails.entries) {
        final path = entry.value;
        if (path != null && path.startsWith('assets/')) {
          final file = File(path);
          expect(
            file.existsSync(),
            isTrue,
            reason: 'Missing thumbnail for ${entry.key}: $path',
          );
          expect(
            file.lengthSync(),
            greaterThan(512),
            reason: 'Thumbnail looks empty for ${entry.key}: $path',
          );
        }
      }
    });

    test('ExerciseInfo treats null, empty, and whitespace videoUrl as no video', () {
      final base = kDefaultExerciseCatalog.first;

      expect(base.copyWith(videoUrl: null).hasVideo, isFalse);
      expect(base.copyWith(videoUrl: '').hasVideo, isFalse);
      expect(base.copyWith(videoUrl: '   ').hasVideo, isFalse);

      final withUrl = base.copyWith(
        videoUrl: '  https://example.com/squat.mp4  ',
        videoThumbnailUrl: '  https://example.com/squat.jpg  ',
      );
      expect(withUrl.hasVideo, isTrue);
      expect(withUrl.effectiveVideoUrl, 'https://example.com/squat.mp4');
      expect(
        withUrl.effectiveVideoThumbnailUrl,
        'https://example.com/squat.jpg',
      );
    });

    test('exerciseCatalogProvider resolves all 36 exercises cleanly', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final catalog = container.read(exerciseCatalogProvider);
      expect(catalog.length, 36);
      for (final info in catalog) {
        expect(info.effectiveVideoUrl, exerciseVideoUrlFor(info.id));
      }
    });
  });

  group('ExerciseVideoCard widget', () {
    testWidgets('shows fallback card and coming-soon label when videoUrl is absent', (
      tester,
    ) async {
      final info = kDefaultExerciseCatalog.first.copyWith(videoUrl: '');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: ExerciseVideoCard(info: info)),
        ),
      );

      expect(find.byKey(const ValueKey('exercise-video-card')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('exercise-video-fallback')),
        findsOneWidget,
      );
      expect(find.text('Video guide coming soon'), findsOneWidget);
      expect(find.byKey(const ValueKey('exercise-video-play-button')), findsNothing);
    });

    testWidgets('lazy-loads video only when tapped and shows error + retry on failure', (
      tester,
    ) async {
      final info = kDefaultExerciseCatalog.first.copyWith(
        videoUrl: 'https://example.com/demo.mp4',
      );
      var initAttempts = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: ExerciseVideoCard(
              info: info,
              controllerFactory: (uri) {
                initAttempts++;
                throw Exception('Offline');
              },
            ),
          ),
        ),
      );

      // Before tapping play: poster is visible and controller was NOT created.
      expect(
        find.byKey(const ValueKey('exercise-video-play-button')),
        findsOneWidget,
      );
      expect(find.text('Video guide'), findsOneWidget);
      expect(initAttempts, 0);

      // Tap play -> attempts initialization -> shows clean error + Retry.
      await tester.tap(find.byKey(const ValueKey('exercise-video-play-button')));
      await tester.pumpAndSettle();

      expect(initAttempts, 1);
      expect(
        find.byKey(const ValueKey('exercise-video-error')),
        findsOneWidget,
      );
      expect(find.text('Unable to load video guide'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('exercise-video-retry-button')),
        findsOneWidget,
      );

      // Tapping Retry triggers a fresh initialization attempt.
      await tester.tap(find.byKey(const ValueKey('exercise-video-retry-button')));
      await tester.pumpAndSettle();
      expect(initAttempts, 2);
    });

    testWidgets('renders fallback and poster cleanly in both light and dark themes', (
      tester,
    ) async {
      final withVideo = kDefaultExerciseCatalog.first.copyWith(
        videoUrl: 'https://example.com/demo.mp4',
      );
      final withoutVideo = kDefaultExerciseCatalog.first;

      for (final theme in [AppTheme.light, AppTheme.dark]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    ExerciseVideoCard(info: withVideo),
                    ExerciseVideoCard(info: withoutVideo),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('Guided timer and camera setup video integration', () {
    testWidgets('GuidedExerciseTimerScreen Watch guide opens sheet without losing timer state', (
      tester,
    ) async {
      final info = kDefaultExerciseCatalog.firstWhere(
        (e) => e.id == 'wall_sit',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            voiceCoachProvider.overrideWithValue(FakeVoiceCoach()),
            workoutHistoryRepositoryProvider.overrideWithValue(
              FakeWorkoutHistoryRepository(),
            ),
            profileRepositoryProvider.overrideWithValue(
              FakeProfileRepository(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: GuidedExerciseTimerScreen(info: info),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));

      final readoutBefore = tester
          .widget<Text>(find.byKey(const ValueKey('timer-big-readout')))
          .data;
      expect(readoutBefore, '00:38');

      await tester.tap(find.byKey(const ValueKey('timer-watch-guide-button')));
      await tester.pumpAndSettle();

      expect(find.text('${info.name} Guide'), findsOneWidget);
      expect(find.byKey(const ValueKey('exercise-video-card')), findsOneWidget);

      await tester.tap(find.byTooltip('Close guide'));
      await tester.pumpAndSettle();

      // Timer remained mounted and kept running / did not reset to 00:40.
      final readoutAfter = tester
          .widget<Text>(find.byKey(const ValueKey('timer-big-readout')))
          .data;
      expect(readoutAfter, isNot('00:40'));
      expect(find.byKey(const ValueKey('timer-phase-label')), findsOneWidget);
    });

    testWidgets('Pose setup banner and sheet expose video guide button for all camera exercises', (
      tester,
    ) async {
      for (final exercise in WorkoutExercise.values) {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.dark,
              home: Scaffold(
                body: Center(
                  child: PoseSetupTutorialBanner(
                    exercise: exercise,
                    onDismiss: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('pose-banner-video-button')),
          findsOneWidget,
        );

        await tester.tap(find.text('Guide'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('pose-setup-watch-video-button')),
          findsOneWidget,
        );

        await tester.tap(find.text('Got it'));
        await tester.pumpAndSettle();
      }
    });
  });
}
