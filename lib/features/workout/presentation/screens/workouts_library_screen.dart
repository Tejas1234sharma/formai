import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/motion.dart';
import '../../domain/entities/exercise_info.dart';
import '../providers/exercise_catalog_provider.dart';
import '../providers/favorite_exercises_provider.dart';
import '../widgets/exercise_card.dart';

/// Workouts tab featuring search, category/difficulty/favorites filters, and
/// the full 36-exercise Kinetiq library.
class WorkoutsLibraryScreen extends ConsumerStatefulWidget {
  const WorkoutsLibraryScreen({super.key});

  @override
  ConsumerState<WorkoutsLibraryScreen> createState() =>
      _WorkoutsLibraryScreenState();
}

class _WorkoutsLibraryScreenState extends ConsumerState<WorkoutsLibraryScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  ExerciseCategory? _selectedCategory;
  ExerciseDifficulty? _selectedDifficulty;
  bool _favoritesOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedCategory = null;
      _selectedDifficulty = null;
      _favoritesOnly = false;
    });
  }

  List<ExerciseInfo> _filterExercises(
    List<ExerciseInfo> all,
    Set<String> favorites,
  ) {
    final trimmed = _query.trim().toLowerCase();
    return all.where((info) {
      if (_favoritesOnly && !favorites.contains(info.id)) return false;
      if (_selectedCategory != null && info.category != _selectedCategory) {
        return false;
      }
      if (_selectedDifficulty != null &&
          info.difficulty != _selectedDifficulty) {
        return false;
      }
      if (trimmed.isNotEmpty && !info.name.toLowerCase().contains(trimmed)) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final allExercises = ref.watch(exerciseCatalogProvider);
    final favorites = ref.watch(favoriteExercisesProvider);
    final filtered = _filterExercises(allExercises, favorites);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final filterSignature =
        '${_query.trim().toLowerCase()}|${_selectedCategory?.name}|${_selectedDifficulty?.name}|$_favoritesOnly';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workouts'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.screenHorizontal),
            child: Center(
              child: Text(
                filtered.length == 1
                    ? '1 exercise'
                    : '${filtered.length} exercises',
                key: const ValueKey('workouts-count-label'),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.s8,
              AppSpacing.screenHorizontal,
              12,
            ),
            child: TextField(
              key: const ValueKey('workouts-search-field'),
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search exercises...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close, size: 18),
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
            ),
          ),

          // Category chips
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenHorizontal,
              ),
              children: [
                _FilterChipItem(
                  key: const ValueKey('category-chip-all'),
                  label: 'All',
                  selected: _selectedCategory == null,
                  onTap: () => setState(() => _selectedCategory = null),
                ),
                for (final category in ExerciseCategory.values) ...[
                  const SizedBox(width: 8),
                  _FilterChipItem(
                    key: ValueKey('category-chip-${category.name}'),
                    label: category.label,
                    selected: _selectedCategory == category,
                    onTap: () => setState(() {
                      _selectedCategory = _selectedCategory == category
                          ? null
                          : category;
                    }),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Difficulty + Favorites chips
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenHorizontal,
              ),
              children: [
                _FilterChipItem(
                  key: const ValueKey('filter-chip-favorites'),
                  label: 'Favorites',
                  icon: _favoritesOnly
                      ? Icons.favorite_rounded
                      : Icons.favorite_border,
                  selected: _favoritesOnly,
                  accentIconWhenSelected: true,
                  onTap: () => setState(() => _favoritesOnly = !_favoritesOnly),
                ),
                const SizedBox(width: 8),
                _FilterChipItem(
                  key: const ValueKey('difficulty-chip-all'),
                  label: 'All levels',
                  selected: _selectedDifficulty == null,
                  onTap: () => setState(() => _selectedDifficulty = null),
                ),
                for (final diff in ExerciseDifficulty.values) ...[
                  const SizedBox(width: 8),
                  _FilterChipItem(
                    key: ValueKey('difficulty-chip-${diff.name}'),
                    label: diff.label,
                    selected: _selectedDifficulty == diff,
                    onTap: () => setState(() {
                      _selectedDifficulty = _selectedDifficulty == diff
                          ? null
                          : diff;
                    }),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Exercise list
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _favoritesOnly
                                ? Icons.favorite_border
                                : Icons.search_off_rounded,
                            size: 36,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _favoritesOnly
                                ? 'No favorite exercises yet'
                                : 'No matching exercises',
                            style: theme.textTheme.titleMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: _clearFilters,
                            child: const Text('Clear filters'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      4,
                      AppSpacing.screenHorizontal,
                      AppSpacing.s32,
                    ),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final info = filtered[index];
                      final card = ExerciseCard(
                        info: info,
                        isFavorite: favorites.contains(info.id),
                        onToggleFavorite: () => ref
                            .read(favoriteExercisesProvider.notifier)
                            .toggle(info.id),
                        onTap: () => context.pushNamed(
                          AppRoutes.exerciseDetailName,
                          pathParameters: {'exercise': info.id},
                        ),
                      );
                      // Stagger first visible batch cleanly when list loads or filters change.
                      if (index < 8) {
                        return StaggeredFadeSlide(
                          key: ValueKey('$filterSignature-${info.id}'),
                          index: index,
                          step: const Duration(milliseconds: 45),
                          duration: const Duration(milliseconds: 300),
                          child: card,
                        );
                      }
                      return card;
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.accentIconWhenSelected = false,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool accentIconWhenSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bg = selected ? colorScheme.primary : colorScheme.surfaceContainerLow;
    final fg = selected ? colorScheme.onPrimary : colorScheme.onSurface;
    final iconColor = (selected && accentIconWhenSelected)
        ? AppColors.accent
        : fg;

    return PressScale(
      pressedScale: 0.96,
      child: Material(
        color: bg,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? colorScheme.primary : colorScheme.outline,
            width: 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 15, color: iconColor),
                  const SizedBox(width: 5),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
