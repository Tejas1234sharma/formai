import 'package:material_ui/material_ui.dart';

import '../../domain/entities/user_profile.dart';

/// Displays computed BMI value and category badge with standard color cues.
class BmiCard extends StatelessWidget {
  const BmiCard({required this.bmi, super.key});

  final BmiResult? bmi;

  Color _categoryColor(BmiCategory category, ColorScheme colorScheme) {
    return switch (category) {
      BmiCategory.underweight => Colors.blue,
      BmiCategory.normal => Colors.green,
      BmiCategory.overweight => Colors.orange,
      BmiCategory.obese => colorScheme.error,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final currentBmi = bmi;

    if (currentBmi == null) {
      return Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(
                Icons.monitor_weight_outlined,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Enter valid height and weight to calculate your BMI.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final badgeColor = _categoryColor(currentBmi.category, colorScheme);
    final normalizedPosition = ((currentBmi.value - 15.0) / 25.0).clamp(
      0.0,
      1.0,
    );

    return Card(
      key: const ValueKey('profile-bmi-card'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'BMI',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    currentBmi.category.label,
                    key: const ValueKey('profile-bmi-category'),
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: badgeColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              currentBmi.formattedValue,
              key: const ValueKey('profile-bmi-value'),
              style: theme.textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: 8,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Stack(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              flex: 35,
                              child: ColoredBox(
                                color: Colors.blue.withValues(alpha: 0.55),
                              ),
                            ),
                            Expanded(
                              flex: 65,
                              child: ColoredBox(
                                color: Colors.green.withValues(alpha: 0.6),
                              ),
                            ),
                            Expanded(
                              flex: 50,
                              child: ColoredBox(
                                color: Colors.orange.withValues(alpha: 0.65),
                              ),
                            ),
                            Expanded(
                              flex: 100,
                              child: ColoredBox(
                                color: colorScheme.error.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                        Positioned(
                          left: (constraints.maxWidth * normalizedPosition) - 3,
                          top: 0,
                          bottom: 0,
                          child: Container(
                            width: 6,
                            decoration: BoxDecoration(
                              color: colorScheme.onSurface,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Underweight < 18.5 · Normal 18.5–24.9 · Overweight 25–29.9 · Obese ≥ 30',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
