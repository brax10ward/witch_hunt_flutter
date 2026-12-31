import 'package:material_ui/material_ui.dart';
import 'package:witch_hunt_flutter/game/player.dart';
import 'package:witch_hunt_flutter/look/backgrounds.dart';
import 'package:witch_hunt_flutter/look/name_grid.dart';
import 'package:witch_hunt_flutter/look/roomy.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/look/woodcut.dart';

/// One step of the Dawn or the Night, on a black card.
class PhaseCard extends StatelessWidget {
  const PhaseCard({
    super.key,
    required this.cut,
    required this.title,
    required this.words,
    this.choices,
    this.aboveButton,
    this.button,
    this.onLeave,
  });

  final Woodcut cut;
  final String title;
  final String words;

  /// The players to choose from. Without them, the picture is large.
  final Widget? choices;

  /// A setting, or the time that's left.
  final Widget? aboveButton;
  final Widget? button;

  /// Goes back to the town, on phones that can.
  final VoidCallback? onLeave;

  @override
  Widget build(BuildContext context) {
    return BlackCard(
      child: Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Roomy(height: 460, child: LayoutBuilder(builder: _page)),
          ),
        ),
      ),
    );
  }

  Widget _page(BuildContext context, BoxConstraints space) {
    final TextTheme text = Theme.of(context).textTheme;
    final Widget? choices = this.choices;
    final double size = choices == null
        ? 150
        : space.maxHeight < 620
        ? 54
        : 78;

    final List<Widget> heading = [
      AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
        height: size,
        alignment: Alignment.center,
        child: CandlelitPrint(cut, height: size),
      ),
      SizedBox(height: choices == null ? 26 : 10),
      Text(title, style: text.headlineMedium, textAlign: TextAlign.center),
      const SizedBox(height: 4),
      Text(
        words,
        style: text.bodyLarge!.copyWith(fontStyle: FontStyle.italic),
        textAlign: TextAlign.center,
      ),
    ];

    return Column(
      children: [
        if (onLeave != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(foregroundColor: Salem.dimBone),
              onPressed: onLeave,
              child: const Text('Back to town'),
            ),
          ),
        if (choices == null) ...[
          const Spacer(flex: 2),
          ...heading,
          const Spacer(flex: 3),
        ] else ...[
          ...heading,
          const SizedBox(height: 18),
          Expanded(child: choices),
          const SizedBox(height: 8),
        ],
        if (aboveButton case final Widget above) ...[
          above,
          const SizedBox(height: 10),
        ],
        // Keeps its place, so that the page doesn't jump between steps.
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: button,
        ),
      ],
    );
  }
}

/// The players as dark tiles that can be found by touch and barely glow.
class NightChoices extends StatelessWidget {
  const NightChoices({
    super.key,
    required this.players,
    required this.pickedId,
    required this.color,
    required this.canPick,
    required this.onPick,
  });

  final List<Player> players;
  final int? pickedId;

  /// The picked player's tile.
  final Color color;

  final bool Function(Player player) canPick;

  /// Called with the player that was tapped, or null if that takes the pick
  /// back.
  final ValueChanged<Player?> onPick;

  @override
  Widget build(BuildContext context) {
    return NameGrid(
      players: players,
      tile: (player) {
        final bool isPicked = player.id == pickedId;
        return _NightTile(
          player: player,
          isPicked: isPicked,
          color: color,
          onTap: canPick(player)
              ? () => onPick(isPicked ? null : player)
              : null,
        );
      },
    );
  }
}

class _NightTile extends StatelessWidget {
  const _NightTile({
    required this.player,
    required this.isPicked,
    required this.color,
    required this.onTap,
  });

  final Player player;
  final bool isPicked;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool isOut = player.isOut;

    return Semantics(
      button: true,
      selected: isPicked,
      enabled: onTap != null,
      label: isOut ? '${player.name}, dead' : player.name,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        color: isPicked
            ? color
            : isOut
            ? Colors.transparent
            : Salem.nightTile,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            // A click or a buzz would tell the table where someone tapped.
            enableFeedback: false,
            onTap: onTap,
            child: CustomPaint(
              painter: CardBorder(
                color: isPicked
                    ? Salem.dimBone
                    : Salem.faintBone.withValues(alpha: isOut ? .25 : .7),
                corner: 6,
                gap: 3,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      player.name,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 28,
                        color: isPicked
                            ? Salem.bone
                            : isOut
                            ? Salem.faintBone.withValues(alpha: .6)
                            : Salem.dimBone,
                        decoration: isOut ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
