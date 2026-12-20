import 'package:material_ui/material_ui.dart';

/// Minimal placeholder screen for scaffolded routes before features are built.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text(
          '$title — not implemented yet',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    );
  }
}
