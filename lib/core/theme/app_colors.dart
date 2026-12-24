import 'package:material_ui/material_ui.dart';

/// Classic minimalist monochrome palette for Kinetiq with one restrained accent.
abstract final class AppColors {
  /// Single sparing solid accent (tiny highlights, spinner, streak flame).
  static const Color accent = Color(0xFFFF5A1F);

  // Clean White palette (default)
  static const Color lightBackground = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightCardElevated = Color(0xFFF4F4F6);
  static const Color lightBorder = Color(0xFFE6E6EA);
  static const Color lightTextPrimary = Color(0xFF0E0E10);
  static const Color lightTextSecondary = Color(0xFF6E6E73);

  // Pure Near-Black Dark palette
  static const Color darkBackground = Color(0xFF0A0A0A);
  static const Color darkCard = Color(0xFF161616);
  static const Color darkCardElevated = Color(0xFF1F1F1F);
  static const Color darkBorder = Color(0xFF262626);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xFF8E8E93);

  // Semantic colors (used sparingly for status badges and BMI scale)
  static const Color success = Color(0xFF24A148);
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFDC2626);
  static const Color info = Color(0xFF2563EB);
}

/// Consistent spacing and shape tokens.
abstract final class AppSpacing {
  static const double s8 = 8;
  static const double s16 = 16;
  static const double s24 = 24;
  static const double s32 = 32;

  static const double screenHorizontal = 24;
  static const double cardRadius = 20;
  static const double cardPadding = 20;
  static const double inputRadius = 16;
  static const double buttonRadius = 16;
  static const double buttonHeight = 58;
}
