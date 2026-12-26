import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../history/domain/entities/workout_session_record.dart';
import '../../../history/presentation/providers/history_providers.dart';
import '../../../profile/domain/usecases/calorie_calculator.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../domain/entities/exercise_info.dart';
import '../../domain/entities/workout_exercise.dart';
import '../../domain/repositories/voice_coach.dart';
import '../providers/voice_coaching_controller.dart';
import '../widgets/exercise_video_card.dart';

enum _TimerPhase { work, rest, completed }

/// Guided minimalist workout timer for non-camera exercises with sets/reps or
/// duration countdown, rest timer between sets, voice cues, and MET calorie
/// logging to local history.
class GuidedExerciseTimerScreen extends ConsumerStatefulWidget {
  const GuidedExerciseTimerScreen({required this.info, super.key});

  final ExerciseInfo info;

  @override
  ConsumerState<GuidedExerciseTimerScreen> createState() =>
      _GuidedExerciseTimerScreenState();
}

class _GuidedExerciseTimerScreenState
    extends ConsumerState<GuidedExerciseTimerScreen> {
  late final DateTime _startedAt;
  late final VoiceCoach _voiceCoach;
  Timer? _ticker;

  _TimerPhase _phase = _TimerPhase.work;
  int _currentSet = 1;
  int _completedSets = 0;
  int _completedReps = 0;
  int _phaseSecondsRemaining = 0;
  int _totalElapsedSeconds = 0;
  int _totalWorkSeconds = 0;
  bool _isPaused = false;
  bool _voiceMuted = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
    _voiceCoach = ref.read(voiceCoachProvider);
    _phaseSecondsRemaining = widget.info.defaultDurationSeconds ?? 0;
    unawaited(_initVoiceAndAnnounceStart());
    _startTicker();
  }

  Future<void> _initVoiceAndAnnounceStart() async {
    try {
      await _voiceCoach.initialize();
      await _speak('Set 1. Start ${widget.info.name}.');
    } catch (_) {
      // Never break workout timer if TTS is unavailable.
    }
  }

  Future<void> _speak(String message) async {
    if (_voiceMuted || !mounted) return;
    try {
      await _voiceCoach.speak(message);
    } catch (_) {
      // Ignore speech errors safely.
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  void _onTick() {
    if (!mounted || _isPaused || _phase == _TimerPhase.completed) return;

    setState(() {
      _totalElapsedSeconds++;
      if (_phase == _TimerPhase.work) {
        _totalWorkSeconds++;
        if (widget.info.isTimedExercise) {
          _phaseSecondsRemaining--;
          if (_phaseSecondsRemaining <= 0) {
            _handleSetFinished();
          }
        }
      } else if (_phase == _TimerPhase.rest) {
        _phaseSecondsRemaining--;
        if (_phaseSecondsRemaining <= 0) {
          _beginNextWorkSet();
        }
      }
    });
  }

  void _handleSetFinished() {
    _completedSets = _currentSet;
    if (!widget.info.isTimedExercise) {
      _completedReps += widget.info.defaultReps ?? 10;
    }

    if (_currentSet >= widget.info.defaultSets) {
      _phase = _TimerPhase.completed;
      _phaseSecondsRemaining = 0;
      _ticker?.cancel();
      unawaited(_speak('Workout complete. Great job!'));
      return;
    }

    _phase = _TimerPhase.rest;
    _phaseSecondsRemaining = widget.info.defaultRestSeconds;
    unawaited(
      _speak(
        'Set $_currentSet complete. Rest $_phaseSecondsRemaining seconds.',
      ),
    );
  }

  void _beginNextWorkSet() {
    _currentSet++;
    _phase = _TimerPhase.work;
    _phaseSecondsRemaining = widget.info.defaultDurationSeconds ?? 0;
    unawaited(_speak('Set $_currentSet. Start ${widget.info.name}.'));
  }

  void _completeRepSetManually() {
    if (_phase != _TimerPhase.work) return;
    setState(_handleSetFinished);
  }

  void _skipRest() {
    if (_phase != _TimerPhase.rest) return;
    setState(_beginNextWorkSet);
  }

  void _addRestTime() {
    if (_phase != _TimerPhase.rest) return;
    setState(() => _phaseSecondsRemaining += 15);
  }

  void _togglePause() {
    setState(() => _isPaused = !_isPaused);
    if (_isPaused) {
      unawaited(_voiceCoach.stop());
    }
  }

  void _toggleMute() {
    setState(() => _voiceMuted = !_voiceMuted);
    if (_voiceMuted) {
      unawaited(_voiceCoach.stop());
    }
  }

  Future<void> _finishSession() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    _ticker?.cancel();
    unawaited(_voiceCoach.stop());

    final endedAt = DateTime.now();
    final elapsedSeconds = _totalElapsedSeconds > 0
        ? _totalElapsedSeconds
        : endedAt.difference(_startedAt).inSeconds.clamp(1, 36000);
    final sessionDuration = Duration(seconds: elapsedSeconds);
    final holdDuration = widget.info.isTimedExercise
        ? Duration(seconds: _totalWorkSeconds > 0 ? _totalWorkSeconds : elapsedSeconds)
        : Duration.zero;

    final weightKg = ref.read(userProfileProvider).value?.weightKg;
    final estimate = CalorieCalculator.calculateWithMet(
      met: widget.info.met,
      weightKg: weightKg,
      duration: sessionDuration,
    );

    final record = NewWorkoutSession(
      exercise: WorkoutExercise.squat,
      customExerciseId: widget.info.id,
      customExerciseName: widget.info.name,
      startedAt: _startedAt,
      endedAt: endedAt,
      reps: widget.info.isTimedExercise ? 0 : _completedReps,
      plankDuration: holdDuration,
      sessionDuration: sessionDuration,
      caloriesBurned: estimate.calories,
      caloriesEstimated: estimate.usedDefaultWeight,
    );

    await ref.read(workoutHistoryRepositoryProvider).saveSession(record);
    unawaited(ref.read(syncControllerProvider.notifier).syncNow());

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Saved ${widget.info.name} (${CalorieCalculator.format(estimate.calories, estimated: estimate.usedDefaultWeight)})',
        ),
      ),
    );
    Navigator.of(context).pop();
  }

  String _formatSeconds(int total) {
    final safe = total < 0 ? 0 : total;
    final mm = (safe ~/ 60).toString().padLeft(2, '0');
    final ss = (safe % 60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  @override
  void dispose() {
    _ticker?.cancel();
    unawaited(_voiceCoach.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final info = widget.info;

    final isRest = _phase == _TimerPhase.rest;
    final isDone = _phase == _TimerPhase.completed;
    final phaseTitle = isDone
        ? 'Workout Complete'
        : (isRest ? 'Rest' : 'Set $_currentSet of ${info.defaultSets}');

    final bigReadout = isDone
        ? _formatSeconds(_totalElapsedSeconds)
        : (info.isTimedExercise || isRest
              ? _formatSeconds(_phaseSecondsRemaining)
              : '${info.defaultReps ?? 10} reps');

    final subtitle = isDone
        ? '$_completedSets sets logged'
        : (isRest
              ? 'Next: Set ${_currentSet + 1} · ${info.name}'
              : (info.isTimedExercise
                    ? 'Hold / perform continuously'
                    : 'Tap Done Set when you finish your reps'));

    return Scaffold(
      appBar: AppBar(
        title: Text(info.name),
        actions: [
          IconButton(
            tooltip: _voiceMuted ? 'Unmute voice cues' : 'Mute voice cues',
            onPressed: _toggleMute,
            icon: Icon(
              _voiceMuted ? Icons.volume_off_outlined : Icons.volume_up_outlined,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Text(
                phaseTitle,
                key: const ValueKey('timer-phase-label'),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: isRest ? AppColors.accent : colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
              Text(
                bigReadout,
                key: const ValueKey('timer-big-readout'),
                textAlign: TextAlign.center,
                style: theme.textTheme.displayLarge?.copyWith(
                  fontSize: 64,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -2.0,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: AppSpacing.s8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.s32),

              // Compact set progress dots
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var s = 1; s <= info.defaultSets; s++)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 28,
                      height: 6,
                      decoration: BoxDecoration(
                        color: s <= _completedSets
                            ? colorScheme.onSurface
                            : (s == _currentSet && !isDone
                                  ? AppColors.accent
                                  : colorScheme.surfaceContainerHigh),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.s24),
              Text(
                'Elapsed ${_formatSeconds(_totalElapsedSeconds)} · MET ${info.met}',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: OutlinedButton.icon(
                  key: const ValueKey('timer-watch-guide-button'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                  onPressed: () => showExerciseVideoSheet(context, info),
                  icon: const Icon(
                    Icons.play_circle_outline_rounded,
                    size: 18,
                    color: AppColors.accent,
                  ),
                  label: const Text('Watch guide'),
                ),
              ),
              const Spacer(),

              if (!isDone) ...[
                if (isRest)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _addRestTime,
                          child: const Text('+15s'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GradientButton(
                          onPressed: _skipRest,
                          label: 'Skip Rest',
                        ),
                      ),
                    ],
                  )
                else ...[
                  if (!info.isTimedExercise) ...[
                    GradientButton(
                      key: const ValueKey('timer-done-set-button'),
                      onPressed: _completeRepSetManually,
                      label: 'Done Set',
                    ),
                    const SizedBox(height: 12),
                  ],
                  OutlinedButton.icon(
                    onPressed: _togglePause,
                    icon: Icon(
                      _isPaused
                          ? Icons.play_arrow_rounded
                          : Icons.pause_rounded,
                    ),
                    label: Text(_isPaused ? 'Resume' : 'Pause'),
                  ),
                ],
                const SizedBox(height: 12),
                TextButton(
                  key: const ValueKey('timer-finish-button'),
                  onPressed: _isSaving ? null : _finishSession,
                  child: Text(_isSaving ? 'Saving...' : 'Finish & Save'),
                ),
              ] else
                GradientButton(
                  key: const ValueKey('timer-finish-button'),
                  onPressed: _isSaving ? null : _finishSession,
                  label: _isSaving ? 'Saving...' : 'Finish & Save',
                ),
              const SizedBox(height: AppSpacing.s8),
            ],
          ),
        ),
      ),
    );
  }
}
