import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/motion.dart';
import '../../domain/entities/scheduled_workout.dart';
import '../providers/schedule_providers.dart';

/// Opens a scrollable bottom sheet to edit or clear one weekday's plan.
Future<void> showDayScheduleEditSheet(
  BuildContext context, {
  required int weekday,
  ScheduledWorkout? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: KinetiqMotion.sheetAnimationStyle,
    builder: (context) =>
        _DayScheduleEditSheet(weekday: weekday, existing: existing),
  );
}

class _DayScheduleEditSheet extends ConsumerStatefulWidget {
  const _DayScheduleEditSheet({required this.weekday, this.existing});

  final int weekday;
  final ScheduledWorkout? existing;

  @override
  ConsumerState<_DayScheduleEditSheet> createState() =>
      _DayScheduleEditSheetState();
}

class _DayScheduleEditSheetState extends ConsumerState<_DayScheduleEditSheet> {
  late ScheduledWorkoutType _selectedType;
  late TextEditingController _targetController;
  TimeOfDay? _reminderTime;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _selectedType = existing?.type ?? ScheduledWorkoutType.squat;
    final defaultTarget = _defaultTargetFor(_selectedType);
    _targetController = TextEditingController(
      text: (existing?.targetValue ?? defaultTarget)?.toString() ?? '',
    );
    if (existing != null &&
        existing.reminderHour != null &&
        existing.reminderMinute != null) {
      _reminderTime = TimeOfDay(
        hour: existing.reminderHour!,
        minute: existing.reminderMinute!,
      );
    }
  }

  @override
  void dispose() {
    _targetController.dispose();
    super.dispose();
  }

  int? _defaultTargetFor(ScheduledWorkoutType type) => switch (type) {
    ScheduledWorkoutType.squat => 15,
    ScheduledWorkoutType.pushUp => 12,
    ScheduledWorkoutType.plank => 45,
    ScheduledWorkoutType.rest => null,
  };

  void _onTypeSelected(ScheduledWorkoutType type) {
    if (_selectedType == type) return;
    setState(() {
      _selectedType = type;
      final defaultTarget = _defaultTargetFor(type);
      _targetController.text = defaultTarget?.toString() ?? '';
      if (type.isRest) {
        _reminderTime = null;
      }
    });
  }

  Future<void> _pickReminderTime() async {
    final controller = ref.read(scheduleControllerProvider.notifier);
    final granted = await controller.hasReminderPermission();

    if (!granted && mounted) {
      final shouldRequest = await _showPermissionExplanationDialog();
      if (!mounted) return;
      if (shouldRequest) {
        final allowed = await controller.requestReminderPermission();
        if (!allowed && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Notifications are disabled. You can still save and follow your schedule.',
              ),
            ),
          );
        }
      }
    }

    if (!mounted) return;
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime ?? const TimeOfDay(hour: 7, minute: 30),
    );
    if (picked != null && mounted) {
      setState(() => _reminderTime = picked);
    }
  }

  Future<bool> _showPermissionExplanationDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.notifications_active_outlined),
        title: const Text('Workout reminders'),
        content: const Text(
          'Allow notifications so Kinetiq can send a gentle reminder at your planned time on workout days. You can always skip this and use the schedule without reminders.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Allow'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final rawTarget = int.tryParse(_targetController.text.trim());
    final target = _selectedType.isRest
        ? null
        : (rawTarget != null && rawTarget > 0 ? rawTarget : null);

    final plan = ScheduledWorkout(
      weekday: widget.weekday,
      type: _selectedType,
      targetValue: target,
      reminderHour: _selectedType.isRest ? null : _reminderTime?.hour,
      reminderMinute: _selectedType.isRest ? null : _reminderTime?.minute,
      updatedAt: DateTime.now(),
    );

    await ref.read(scheduleControllerProvider.notifier).saveDayPlan(plan);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _clearDay() async {
    setState(() => _isSaving = true);
    await ref
        .read(scheduleControllerProvider.notifier)
        .clearDayPlan(widget.weekday);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final dayName = ScheduledWorkout.fullNameFor(widget.weekday);
    final isPlank = _selectedType == ScheduledWorkoutType.plank;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Plan for $dayName',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Workout',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final type in ScheduledWorkoutType.values)
                  ChoiceChip(
                    label: Text(type.label),
                    selected: _selectedType == type,
                    onSelected: (_) => _onTypeSelected(type),
                  ),
              ],
            ),
            if (!_selectedType.isRest) ...[
              const SizedBox(height: 18),
              TextField(
                controller: _targetController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: isPlank ? 'Target hold (seconds)' : 'Target reps',
                  hintText: isPlank ? 'e.g. 60' : 'e.g. 15',
                  border: const OutlineInputBorder(),
                  prefixIcon: Icon(
                    isPlank ? Icons.timer_outlined : Icons.repeat,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.notifications_outlined,
                  color: colorScheme.primary,
                ),
                title: const Text('Reminder time'),
                subtitle: Text(
                  _reminderTime == null
                      ? 'No reminder set'
                      : _reminderTime!.format(context),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_reminderTime != null)
                      IconButton(
                        tooltip: 'Remove reminder',
                        onPressed: () => setState(() => _reminderTime = null),
                        icon: const Icon(Icons.close),
                      ),
                    TextButton(
                      onPressed: _isSaving ? null : _pickReminderTime,
                      child: Text(_reminderTime == null ? 'Set' : 'Change'),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                if (widget.existing != null) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSaving ? null : _clearDay,
                      child: const Text('Clear day'),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _isSaving ? null : _save,
                    child: const Text('Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
