import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// App-wide typography powered by Inter with extra-bold tight headings.
abstract final class AppTextStyles {
  static TextTheme buildTextTheme({
    required Color primary,
    required Color secondary,
  }) {
    final base = GoogleFonts.interTextTheme();
    return base.copyWith(
      displayLarge: base.displayLarge?.copyWith(
        color: primary,
        fontSize: 44,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.4,
        height: 1.05,
      ),
      headlineLarge: base.headlineLarge?.copyWith(
        color: primary,
        fontSize: 34,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.0,
        height: 1.1,
      ),
      headlineMedium: base.headlineMedium?.copyWith(
        color: primary,
        fontSize: 28,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.7,
        height: 1.15,
      ),
      headlineSmall: base.headlineSmall?.copyWith(
        color: primary,
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
      titleLarge: base.titleLarge?.copyWith(
        color: primary,
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
      titleMedium: base.titleMedium?.copyWith(
        color: primary,
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      titleSmall: base.titleSmall?.copyWith(
        color: primary,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
      ),
      bodyLarge: base.bodyLarge?.copyWith(
        color: primary,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.45,
      ),
      bodyMedium: base.bodyMedium?.copyWith(
        color: primary,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.45,
      ),
      bodySmall: base.bodySmall?.copyWith(
        color: secondary,
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
        height: 1.35,
      ),
      labelLarge: base.labelLarge?.copyWith(
        color: primary,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      labelMedium: base.labelMedium?.copyWith(
        color: secondary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      labelSmall: base.labelSmall?.copyWith(
        color: secondary,
        fontSize: 11,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}
