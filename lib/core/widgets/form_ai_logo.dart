import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Displays the Kinetiq logo from `assets/images/logo.png`, zoomed cleanly
/// so the running figure and speed lines stay prominent in-app while the
/// source file itself preserves Android adaptive icon safe-zone margins.
class FormAiLogo extends StatelessWidget {
  const FormAiLogo({this.size = 132, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ClipRect(
        child: Transform.scale(
          scale: 1.6,
          child: Image.asset(
            'assets/images/logo.png',
            width: size,
            height: size,
            fit: BoxFit.contain,
            errorBuilder: (context, _, _) => Icon(
              Icons.directions_run_rounded,
              color: AppColors.accent,
              size: size * 0.5,
            ),
          ),
        ),
      ),
    );
  }
}
