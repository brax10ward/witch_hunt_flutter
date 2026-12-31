import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Gives a page all the height there is, but never less than [height]. On
/// smaller screens the page scrolls instead of being squeezed.
class Roomy extends StatelessWidget {
  const Roomy({super.key, required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Larger text needs more room.
    final double needed = MediaQuery.textScalerOf(context).scale(height);
    return LayoutBuilder(
      builder: (_, space) => SingleChildScrollView(
        physics: space.maxHeight >= needed
            ? const NeverScrollableScrollPhysics()
            : null,
        child: SizedBox(height: max(needed, space.maxHeight), child: child),
      ),
    );
  }
}
