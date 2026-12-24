import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Displays the Kinetiq logo cleanly from `assets/images/logo.png` without
/// cropping or zooming past its edges.
class FormAiLogo extends StatelessWidget {
  const FormAiLogo({this.size = 132, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/logo.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (context, _, _) => Icon(
        Icons.directions_run_rounded,
        color: AppColors.accent,
        size: size * 0.5,
      ),
    );
  }
}
