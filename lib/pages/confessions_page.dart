import 'package:material_ui/material_ui.dart';
import 'package:witch_hunt_flutter/game/player.dart';
import 'package:witch_hunt_flutter/look/backgrounds.dart';
import 'package:witch_hunt_flutter/look/hourglass.dart';
import 'package:witch_hunt_flutter/look/name_grid.dart';
import 'package:witch_hunt_flutter/look/printed_button.dart';
import 'package:witch_hunt_flutter/look/roomy.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/look/woodcut.dart';
import 'package:witch_hunt_flutter/look/running_out.dart';
import 'package:witch_hunt_flutter/table/game_table.dart';
import 'package:witch_hunt_flutter/table/host_table.dart';
import 'package:witch_hunt_flutter/table/scene.dart';

/// The time to confess. Everyone who does, or who has Asylum, is marked here,
/// so that the game knows what becomes of the victim.
class ConfessionsPage extends StatelessWidget {
  const ConfessionsPage({
    super.key,
    required this.table,
    required this.host,
    required this.scene,
  });

  final GameTable table;
  final HostTable? host;
  final ConfessionScene scene;

  @override
  Widget build(BuildContext context) {
    return Parchment(
      child: Scaffold(
        body: SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Roomy(height: 560, child: Builder(builder: _page)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _page(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final HostTable? host = this.host;
    final Player? me = table.me;

    return Column(
      children: [
        Row(
          children: [
            RunningOut(
              countdown: scene.countdown,
              builder: (_, passed) => AnimatedBuilder(
                animation: passed,
                builder: (_, _) => Column(
                  children: [
                    Hourglass(left: 1 - passed.value, height: 124),
                    const SizedBox(height: 4),
                    SizedBox(
                      width: 84,
                      child: Text(
                        '${(scene.countdown.total.inSeconds * (1 - passed.value)).ceil()}',
                        style: text.titleLarge,
                        textAlign: TextAlign.center,
                        semanticsLabel: 'Seconds left',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(child: Text('Confess', style: text.displayMedium)),
                  const SizedBox(height: 4),
                  Text(
                    'Turn over one of your own Tryal cards, and you can’t be killed tonight.',
                    style: text.bodyMedium!.copyWith(
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const Print(Woodcut.ornament, height: 24, color: Salem.fadedInk),
        Text(
          host != null
              ? 'Tap whoever confesses or has Asylum.'
              : me == null || me.isOut
              ? 'Who will confess?'
              : 'Tap your name if you confess or have Asylum.',
          style: text.bodyLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Expanded(
          child: NameGrid(
            players: [
              for (final Player player in table.town.players)
                if (!player.isOut) player,
            ],
            tallest: 66,
            tile: (player) {
              final bool isSpared = scene.sparedIds.contains(player.id);
              return _ConfessionSlip(
                player: player,
                isSpared: isSpared,
                hasGavel: player.id == scene.savedId,
                isMe: player == me,
                onTap: table.canSpare(player)
                    ? () => table.setSpared(player, isSpared: !isSpared)
                    : null,
              );
            },
          ),
        ),
        if (host != null) ...[
          const SizedBox(height: 10),
          PrintedButton(
            label: 'Turn Over the Kill Card',
            onPressed: host.turnCard,
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Salem.ink),
            onPressed: host.restartNight,
            child: const Text('Start the night over'),
          ),
        ],
      ],
    );
  }
}

/// A player's name, stamped once they're safe.
class _ConfessionSlip extends StatelessWidget {
  const _ConfessionSlip({
    required this.player,
    required this.isSpared,
    required this.hasGavel,
    required this.isMe,
    required this.onTap,
  });

  final Player player;
  final bool isSpared;
  final bool hasGavel;

  /// Whether this phone belongs to the player.
  final bool isMe;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color ink = isSpared ? Salem.slip : Salem.ink;

    return Semantics(
      button: onTap != null,
      selected: isSpared,
      label: [
        player.name,
        if (isSpared) 'safe',
        if (hasGavel) 'has the Gavel',
      ].join(', '),
      excludeSemantics: true,
      child: Material(
        color: isSpared ? Salem.fadedInk : Salem.slip,
        elevation: 1.5,
        shadowColor: const Color(0xFF3A2408),
        child: InkWell(
          onTap: onTap,
          child: CustomPaint(
            painter: CardBorder(
              color: isMe && !isSpared
                  ? Salem.blood
                  : ink.withValues(alpha: .7),
              corner: 6,
              gap: 3,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        player.name,
                        maxLines: 1,
                        style: TextStyle(fontSize: 24, color: ink),
                      ),
                    ),
                  ),
                  if (hasGavel) Print(Woodcut.gavel, height: 28, color: ink),
                  if (isSpared) ...[
                    const SizedBox(width: 6),
                    Icon(Icons.check, size: 24, color: ink),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
