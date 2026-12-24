import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../storage/storage_providers.dart';

part 'theme_mode_provider.g.dart';

const String kThemeModePrefsKey = 'app_theme_mode';

/// Persists and exposes the user's chosen [ThemeMode] (defaults to Light).
@Riverpod(keepAlive: true)
class ThemeModeController extends _$ThemeModeController {
  @override
  ThemeMode build() {
    unawaited(_loadSavedMode());
    return ThemeMode.light;
  }

  Future<void> _loadSavedMode() async {
    try {
      final prefs = await ref.read(sharedPreferencesProvider.future);
      final raw = prefs.getString(kThemeModePrefsKey);
      final loaded = switch (raw) {
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        'light' => ThemeMode.light,
        _ => ThemeMode.light,
      };
      if (ref.mounted && loaded != state) {
        state = loaded;
      }
    } catch (_) {
      // Keep default Clean White theme if preferences cannot be read.
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    try {
      final prefs = await ref.read(sharedPreferencesProvider.future);
      await prefs.setString(kThemeModePrefsKey, mode.name);
    } catch (_) {
      // Keep in-memory change even if persistence fails.
    }
  }
}
