import 'package:auto_size_text/auto_size_text.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:witch_hunt_flutter/game/player.dart';

/// The players, as large tiles that are easy to tap in the dark.
class PlayersGrid extends StatelessWidget {
  const PlayersGrid({
    super.key,
    required this.players,
    required this.picked,
    required this.onPick,
    this.color,
    this.pickedColor,
  });

  final List<Player> players;
  final Player? picked;

  /// Called with the player that was tapped, or null if that takes the pick
  /// back. When this is null, nobody can be picked yet.
  final ValueChanged<Player?>? onPick;

  final Color? color;
  final Color? pickedColor;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
      ),
      itemCount: players.length,
      itemBuilder: (BuildContext context, int index) {
        final Player player = players[index];
        final bool isPicked = player == picked;

        return _PlayerTile(
          player: player,
          color: isPicked
              ? pickedColor ?? Colors.red.shade300
              : color ?? Colors.brown.shade300,
          onTap: onPick == null || player.isOut
              ? null
              : () => onPick!(isPicked ? null : player),
        );
      },
    );
  }
}

class _PlayerTile extends StatelessWidget {
  const _PlayerTile({
    required this.player,
    required this.color,
    required this.onTap,
  });

  final Player player;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(1.5),
      child: InkWell(
        // A click or a buzz would tell the table where someone tapped.
        enableFeedback: false,
        onTap: onTap,
        child: Container(
          foregroundDecoration: player.isOut
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: Colors.black54,
                )
              : null,
          decoration: BoxDecoration(
            border: Border.all(),
            borderRadius: BorderRadius.circular(20),
            color: color,
          ),
          padding: const EdgeInsets.all(8),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Center(
                child: AutoSizeText(
                  player.name,
                  maxLines: 1,
                  style: const TextStyle(fontSize: 50),
                ),
              ),
              if (player.isOut)
                const Positioned.fill(
                  child: FittedBox(
                    child: Icon(CupertinoIcons.xmark, semanticLabel: 'Dead'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
