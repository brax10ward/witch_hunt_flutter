import 'package:auto_size_text/auto_size_text.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/drawer.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/game/player.dart';
import 'package:witch_hunt_flutter/moderator_scripts.dart';
import 'package:witch_hunt_flutter/narrator.dart';
import 'package:witch_hunt_flutter/phase_button.dart';
import 'package:witch_hunt_flutter/players_grid.dart';

enum _Step { ready, opening, choosing }

class BlackCatPhaseScreen extends StatefulWidget {
  const BlackCatPhaseScreen({super.key});

  static const routeName = '/black-cat-phase';

  @override
  State<BlackCatPhaseScreen> createState() => _BlackCatPhaseScreenState();
}

class _BlackCatPhaseScreenState extends State<BlackCatPhaseScreen> {
  _Step step = _Step.ready;
  Player? picked;

  Future<void> start() async {
    setState(() => step = _Step.opening);
    await speakStartBlackCat(context.read<Narrator>());
    if (!mounted) return;
    setState(() => step = _Step.choosing);
  }

  void finish() {
    context.read<Game>().giveBlackCat(picked!);
    speakEndBlackCat(context.read<Narrator>());
  }

  void startOver() {
    setState(() {
      step = _Step.ready;
      picked = null;
    });
    context.read<Game>().takeBlackCat();
  }

  @override
  Widget build(BuildContext context) {
    final Game game = context.watch<Game>();
    final Player? blackCat = game.blackCat;

    return Scaffold(
      appBar: AppBar(title: const Text('Black Cat Phase')),
      drawer: const MainDrawer(),
      body: game.players.isEmpty
          ? const NoPlayers()
          : blackCat != null
          ? RevealDecision(name: blackCat.name)
          : PlayersGrid(
              players: game.players,
              picked: picked,
              onPick: step == _Step.choosing
                  ? (player) => setState(() => picked = player)
                  : null,
            ),
      floatingActionButton: game.players.isEmpty
          ? null
          : blackCat != null
          ? PhaseButton(
              icon: CupertinoIcons.refresh_thick,
              label: 'Start the phase over',
              onPressed: startOver,
            )
          : switch (step) {
              _Step.ready => PhaseButton(
                icon: Icons.play_arrow,
                label: 'Start the phase',
                onPressed: start,
              ),
              _Step.opening || _Step.choosing => PhaseButton(
                icon: Icons.check,
                label: 'Confirm choice',
                onPressed: picked == null ? null : finish,
              ),
            },
    );
  }
}

/// Keeps the choice hidden until everyone's eyes are open.
class RevealDecision extends StatefulWidget {
  const RevealDecision({super.key, required this.name});

  final String name;

  @override
  State<RevealDecision> createState() => _RevealDecisionState();
}

class _RevealDecisionState extends State<RevealDecision> {
  bool isRevealed = false;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: isRevealed
          ? AutoSizeText(
              widget.name,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displaySmall,
            )
          : TextButton(
              onPressed: () => setState(() => isRevealed = true),
              child: const Text('Reveal Decision'),
            ),
    );
  }
}
