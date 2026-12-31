import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/confessions.dart';
import 'package:witch_hunt_flutter/drawer.dart';
import 'package:witch_hunt_flutter/game/attack.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/game/player.dart';
import 'package:witch_hunt_flutter/moderator_scripts.dart';
import 'package:witch_hunt_flutter/narrator.dart';
import 'package:witch_hunt_flutter/phase_button.dart';
import 'package:witch_hunt_flutter/players_grid.dart';

enum _Step {
  ready('Night Phase'),
  opening('Night Phase'),
  witches('Witch Phase'),
  witchesClosing('Constable Phase'),
  constable('Constable Phase'),
  closing('Phase Finished');

  const _Step(this.title);

  final String title;
}

class NightPhaseScreen extends StatefulWidget {
  const NightPhaseScreen({super.key});

  static const routeName = '/night-phase';

  @override
  State<NightPhaseScreen> createState() => _NightPhaseScreenState();
}

class _NightPhaseScreenState extends State<NightPhaseScreen> {
  _Step step = _Step.ready;
  Player? victim;
  Player? saved;

  Narrator get narrator => context.read<Narrator>();

  Future<void> start() async {
    setState(() => step = _Step.opening);
    await speakStartNightPhase(narrator);
    if (!mounted) return;
    setState(() => step = _Step.witches);
  }

  Future<void> finishWitches() async {
    if (!context.read<Game>().hasConstable) {
      return finishNight(lastLine: endNightWitchPhase);
    }

    setState(() => step = _Step.witchesClosing);
    await speakEndNightWitchPhase(narrator);
    if (!mounted) return;
    setState(() => step = _Step.constable);
    await narrator.say(constableStart);
  }

  Future<void> finishNight({required String lastLine}) async {
    // Saved before anything is said, so that closing the app can't lose it.
    context.read<Game>().startConfessions(victim: victim!, saved: saved);
    setState(() => step = _Step.closing);
    await speakEndNightPhase(narrator, lastLine: lastLine);
    if (!mounted) return;
    setState(() {
      step = _Step.ready;
      victim = null;
      saved = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Game game = context.watch<Game>();
    final Attack? attack = game.attack;
    final bool isConfessing = step == _Step.ready && attack != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isConfessing ? _Step.closing.title : step.title),
      ),
      drawer: const MainDrawer(),
      body: isConfessing ? Confessions(attack: attack) : _choices(game),
      floatingActionButton: isConfessing
          ? PhaseButton(
              icon: CupertinoIcons.refresh_thick,
              label: 'Start the night over',
              onPressed: game.restartNight,
            )
          : game.players.isEmpty
          ? null
          : _button(),
    );
  }

  Widget _choices(Game game) {
    if (game.players.isEmpty) return const NoPlayers();

    return switch (step) {
      _Step.ready => Column(
        children: [
          SwitchListTile(
            title: const Text('The Constable is in play'),
            subtitle: const Text('Turn off once the card is revealed.'),
            value: game.hasConstable,
            onChanged: (value) => game.hasConstable = value,
          ),
          Expanded(
            child: PlayersGrid(
              players: game.players,
              picked: null,
              onPick: null,
            ),
          ),
        ],
      ),
      _Step.opening || _Step.witches => PlayersGrid(
        players: game.players,
        picked: victim,
        onPick: step == _Step.witches
            ? (player) => setState(() => victim = player)
            : null,
      ),
      _Step.witchesClosing || _Step.constable => PlayersGrid(
        players: game.players,
        picked: saved,
        color: Colors.red.shade300,
        pickedColor: Colors.green.shade300,
        onPick: step == _Step.constable
            ? (player) => setState(() => saved = player)
            : null,
      ),
      _Step.closing => const Center(
        child: Icon(CupertinoIcons.eyeglasses, size: 200),
      ),
    };
  }

  Widget? _button() => switch (step) {
    _Step.ready => PhaseButton(
      icon: Icons.play_arrow,
      label: 'Start the night',
      onPressed: start,
    ),
    _Step.opening || _Step.witches => PhaseButton(
      icon: Icons.check,
      label: 'Confirm choice',
      onPressed: victim == null ? null : finishWitches,
    ),
    _Step.witchesClosing || _Step.constable => PhaseButton(
      icon: Icons.check,
      label: 'Confirm choice',
      // Works without a choice, so that the night can't get stuck if the
      // Constable turns out to be gone.
      onPressed: step == _Step.constable
          ? () => finishNight(lastLine: constableEnd)
          : null,
    ),
    _Step.closing => null,
  };
}
