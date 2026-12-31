import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/game/attack.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/game/player.dart';
import 'package:witch_hunt_flutter/look/backgrounds.dart';
import 'package:witch_hunt_flutter/look/hourglass.dart';
import 'package:witch_hunt_flutter/look/name_grid.dart';
import 'package:witch_hunt_flutter/look/printed_button.dart';
import 'package:witch_hunt_flutter/look/roomy.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/look/woodcut.dart';
import 'package:witch_hunt_flutter/screens/verdict.dart';

/// The time to confess. Everyone who does, or who has Asylum, is marked here,
/// so that the game knows what becomes of the victim.
class Confessions extends StatefulWidget {
  const Confessions({super.key, required this.attack});

  static const Duration time = Duration(seconds: 45);

  final Attack attack;

  @override
  State<Confessions> createState() => _ConfessionsState();
}

class _ConfessionsState extends State<Confessions>
    with SingleTickerProviderStateMixin {
  late final AnimationController sand =
      AnimationController(
          vsync: this,
          duration: Confessions.time,
          // The countdown is part of the game, not decoration.
          animationBehavior: AnimationBehavior.preserve,
        )
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) showVerdict();
        })
        ..forward();

  @override
  void dispose() {
    sand.dispose();
    super.dispose();
  }

  Future<void> showVerdict() async {
    // From here on the verdict is given once, by whichever came first: the
    // button or the end of the countdown.
    sand.stop();
    final bool? isKilled = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0xE60E0C0A),
      builder: (_) => Verdict(attack: widget.attack),
    );
    if (isKilled == null || !mounted) return;
    // The town is shown first, so that the name is crossed off in plain sight.
    final Game game = context.read<Game>();
    final ModalRoute<void>? page = ModalRoute.of(context);
    Navigator.of(context).pop();
    await page?.completed;
    game.finishNight(isKilled: isKilled);
  }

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
    final Game game = context.read<Game>();
    final TextTheme text = Theme.of(context).textTheme;
    final Attack attack = widget.attack;

    return Column(
      children: [
        Row(
          children: [
            AnimatedBuilder(
              animation: sand,
              builder: (_, _) => Column(
                children: [
                  Hourglass(left: 1 - sand.value, height: 124),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 84,
                    child: Text(
                      '${(Confessions.time.inSeconds * (1 - sand.value)).ceil()}',
                      style: text.titleLarge,
                      textAlign: TextAlign.center,
                      semanticsLabel: 'Seconds left',
                    ),
                  ),
                ],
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
          'Tap whoever confesses or has Asylum.',
          style: text.bodyLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Expanded(
          child: NameGrid(
            players: [
              for (final Player player in game.players)
                if (!player.isOut) player,
            ],
            tallest: 66,
            tile: (player) {
              final bool isSpared = attack.spared.contains(player);
              return _ConfessionSlip(
                player: player,
                isSpared: isSpared,
                hasGavel: player == attack.saved,
                onTap: () => game.setSpared(player, isSpared: !isSpared),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        PrintedButton(label: 'Turn Over the Kill Card', onPressed: showVerdict),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: Salem.ink),
          onPressed: game.restartNight,
          child: const Text('Start the night over'),
        ),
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
    required this.onTap,
  });

  final Player player;
  final bool isSpared;
  final bool hasGavel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color ink = isSpared ? Salem.slip : Salem.ink;

    return Semantics(
      button: true,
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
              color: ink.withValues(alpha: .7),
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
