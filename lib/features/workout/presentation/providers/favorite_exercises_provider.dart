import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences key storing favorited exercise catalog IDs.
const String kFavoriteExerciseIdsPrefsKey = 'favorite_exercise_ids_v1';

/// Offline-persisted set of favorited exercise IDs.
final favoriteExercisesProvider =
    NotifierProvider<FavoriteExercisesController, Set<String>>(
      FavoriteExercisesController.new,
    );

class FavoriteExercisesController extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    unawaited(_load());
    return <String>{};
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(kFavoriteExerciseIdsPrefsKey);
      if (saved != null && ref.mounted) {
        state = saved.toSet();
      }
    } catch (_) {
      // Ignore persistence failures gracefully (e.g. missing plugin in tests).
    }
  }

  Future<void> toggle(String exerciseId) async {
    final next = Set<String>.of(state);
    if (!next.add(exerciseId)) {
      next.remove(exerciseId);
    }
    state = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        kFavoriteExerciseIdsPrefsKey,
        next.toList(growable: false),
      );
    } catch (_) {
      // Keep in-memory state working even if disk write fails.
    }
  }
}
