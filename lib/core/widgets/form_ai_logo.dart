import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Displays the transparent-background Kinetiq logo cleanly from
/// `assets/images/logo_transparent.png` without cropping or box artifacts.
class FormAiLogo extends StatelessWidget {
  const FormAiLogo({this.size = 156, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/logo_transparent.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (context, _, _) => Icon(
        Icons.directions_run_rounded,
        color: AppColors.accent,
        size: size * 0.5,
      ),
    );
  }
}
