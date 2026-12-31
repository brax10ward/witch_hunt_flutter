import 'package:material_ui/material_ui.dart';
import 'package:witch_hunt_flutter/game/player.dart';

/// The players in two columns, as large as the space allows. It only scrolls
/// when the names wouldn't be easy to tap otherwise.
class NameGrid extends StatelessWidget {
  const NameGrid({
    super.key,
    required this.players,
    required this.tile,
    this.gap = 10,
    this.tallest = 84,
  });

  final List<Player> players;
  final Widget Function(Player player) tile;
  final double gap;
  final double tallest;

  static const double _shortest = 50;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, space) {
        final int rows = (players.length / 2).ceil();
        final double height = rows == 0
            ? tallest
            : ((space.maxHeight - gap * (rows - 1)) / rows).clamp(
                _shortest,
                tallest,
              );
        return GridView.builder(
          padding: EdgeInsets.zero,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: gap,
            mainAxisSpacing: gap,
            mainAxisExtent: height,
          ),
          itemCount: players.length,
          itemBuilder: (context, i) => tile(players[i]),
        );
      },
    );
  }
}
