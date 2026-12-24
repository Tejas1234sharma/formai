import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/theme_mode_provider.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../auth/presentation/widgets/account_sync_card.dart';
import '../../../history/presentation/providers/history_providers.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/usecases/bmi_calculator.dart';
import '../../domain/usecases/profile_validator.dart';
import '../providers/profile_providers.dart';
import '../providers/weekly_goal_provider.dart';
import '../widgets/bmi_card.dart';

/// Offline user profile editor with validation and live BMI calculation.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();

  FitnessGoal _selectedGoal = FitnessGoal.stayFit;
  bool _hydrated = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _heightController.addListener(_onMetricsChanged);
    _weightController.addListener(_onMetricsChanged);
  }

  @override
  void dispose() {
    _heightController.removeListener(_onMetricsChanged);
    _weightController.removeListener(_onMetricsChanged);
    _nameController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  void _onMetricsChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _hydrateFrom(UserProfile? profile) {
    if (_hydrated) return;
    _hydrated = true;
    if (profile == null) return;

    _nameController.text = profile.name;
    _ageController.text = '${profile.age}';
    _heightController.text = _formatNumber(profile.heightCm);
    _weightController.text = _formatNumber(profile.weightKg);
    _selectedGoal = profile.goal;
  }

  String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return '${value.toInt()}';
    }
    return value.toStringAsFixed(1);
  }

  BmiResult? get _liveBmi {
    final height = double.tryParse(_heightController.text.trim());
    final weight = double.tryParse(_weightController.text.trim());
    if (height == null || weight == null) return null;
    if (height < ProfileValidator.minHeightCm ||
        height > ProfileValidator.maxHeightCm ||
        weight < ProfileValidator.minWeightKg ||
        weight > ProfileValidator.maxWeightKg) {
      return null;
    }
    return BmiCalculator.calculate(heightCm: height, weightKg: weight);
  }

  Future<void> _save() async {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    setState(() => _isSaving = true);
    final profile = UserProfile(
      name: _nameController.text.trim(),
      age: int.parse(_ageController.text.trim()),
      heightCm: double.parse(_heightController.text.trim()),
      weightKg: double.parse(_weightController.text.trim()),
      goal: _selectedGoal,
      updatedAt: DateTime.now(),
    );

    await ref.read(profileControllerProvider.notifier).saveProfile(profile);

    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile saved.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(userProfileProvider);
    final streak = ref.watch(streakSummaryProvider);
    final weeklyGoal = ref.watch(weeklyGoalControllerProvider);
    final themeMode = ref.watch(themeModeControllerProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Could not load your profile right now. Please try again.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (profile) {
          _hydrateFrom(profile);
          final bmi = _liveBmi ?? profile?.bmi;

          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.s16,
                AppSpacing.screenHorizontal,
                AppSpacing.s32,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AccountSyncCard(),
                    const SizedBox(height: AppSpacing.s16),
                    Card(
                      key: const ValueKey('profile-theme-card'),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.palette_outlined,
                                  size: 20,
                                  color: colorScheme.primary,
                                ),
                                const SizedBox(width: AppSpacing.s8),
                                Text(
                                  'Appearance',
                                  style: theme.textTheme.titleMedium,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.s8),
                            Text(
                              'Theme',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.s8),
                            SizedBox(
                              width: double.infinity,
                              child: SegmentedButton<ThemeMode>(
                                key: const ValueKey('profile-theme-selector'),
                                segments: const [
                                  ButtonSegment(
                                    value: ThemeMode.dark,
                                    label: Text('Dark'),
                                    icon: Icon(Icons.dark_mode_outlined, size: 18),
                                  ),
                                  ButtonSegment(
                                    value: ThemeMode.light,
                                    label: Text('Light'),
                                    icon: Icon(Icons.light_mode_outlined, size: 18),
                                  ),
                                  ButtonSegment(
                                    value: ThemeMode.system,
                                    label: Text('System'),
                                    icon: Icon(Icons.settings_brightness_outlined, size: 18),
                                  ),
                                ],
                                selected: {themeMode},
                                onSelectionChanged: (selection) {
                                  ref
                                      .read(themeModeControllerProvider.notifier)
                                      .setThemeMode(selection.first);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    Card(
                      key: const ValueKey('profile-weekly-goal-card'),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Weekly goal',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Workouts target for your Home ring',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              key: const ValueKey('profile-goal-decrease'),
                              tooltip: 'Decrease weekly goal',
                              onPressed: weeklyGoal <= kMinWeeklyWorkoutGoal
                                  ? null
                                  : () => ref
                                        .read(
                                          weeklyGoalControllerProvider.notifier,
                                        )
                                        .setGoal(weeklyGoal - 1),
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            Text(
                              '$weeklyGoal',
                              key: const ValueKey('profile-weekly-goal-value'),
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            IconButton(
                              key: const ValueKey('profile-goal-increase'),
                              tooltip: 'Increase weekly goal',
                              onPressed: weeklyGoal >= kMaxWeeklyWorkoutGoal
                                  ? null
                                  : () => ref
                                        .read(
                                          weeklyGoalControllerProvider.notifier,
                                        )
                                        .setGoal(weeklyGoal + 1),
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    Card(
                      key: const ValueKey('profile-best-streak-card'),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHigh,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.local_fire_department,
                                color: AppColors.accent,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Best streak',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  Text(
                                    '${streak.bestStreak} ${streak.bestStreak == 1 ? 'day' : 'days'}',
                                    key: const ValueKey(
                                      'profile-best-streak-value',
                                    ),
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              'Current: ${streak.currentStreak}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    BmiCard(bmi: bmi),
                    const SizedBox(height: AppSpacing.s16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Your details',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Weight is used to estimate calories burned during workouts.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              key: const ValueKey('profile-name-field'),
                              controller: _nameController,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText: 'Name',
                                hintText: 'e.g. Aarav',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                              validator: ProfileValidator.validateName,
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              key: const ValueKey('profile-age-field'),
                              controller: _ageController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Age',
                                hintText: '10–100',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.cake_outlined),
                              ),
                              validator: ProfileValidator.validateAge,
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              key: const ValueKey('profile-height-field'),
                              controller: _heightController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Height (cm)',
                                hintText: '100–250',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.height),
                              ),
                              validator: ProfileValidator.validateHeightCm,
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              key: const ValueKey('profile-weight-field'),
                              controller: _weightController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Weight (kg)',
                                hintText: '30–300',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.monitor_weight_outlined),
                              ),
                              validator: ProfileValidator.validateWeightKg,
                            ),
                            const SizedBox(height: 18),
                            Text(
                              'Fitness goal',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final goal in FitnessGoal.values)
                                  ChoiceChip(
                                    key: ValueKey('profile-goal-${goal.name}'),
                                    label: Text(goal.label),
                                    selected: _selectedGoal == goal,
                                    onSelected: (_) =>
                                        setState(() => _selectedGoal = goal),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s24),
                    GradientButton(
                      key: const ValueKey('profile-save-button'),
                      onPressed: _isSaving ? null : _save,
                      icon: Icons.save_outlined,
                      label: _isSaving ? 'Saving...' : 'Save profile',
                    ),
                    const SizedBox(height: AppSpacing.s16),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
