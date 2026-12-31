import 'package:material_ui/material_ui.dart';

/// The round button that moves a phase along. It's grey until it can be used.
class PhaseButton extends StatelessWidget {
  const PhaseButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      backgroundColor: onPressed == null ? Colors.grey : null,
      enableFeedback: false,
      onPressed: onPressed,
      tooltip: label,
      child: Icon(icon),
    );
  }
}

/// Shown in place of the players when nobody has been added.
class NoPlayers extends StatelessWidget {
  const NoPlayers({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('Add players from the menu first.'));
  }
}
