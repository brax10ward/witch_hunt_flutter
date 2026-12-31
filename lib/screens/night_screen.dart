import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/game/attack.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/game/player.dart';
import 'package:witch_hunt_flutter/look/fuse.dart';
import 'package:witch_hunt_flutter/look/phase_page.dart';
import 'package:witch_hunt_flutter/look/printed_button.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/look/woodcut.dart';
import 'package:witch_hunt_flutter/narration/line.dart';
import 'package:witch_hunt_flutter/narration/pace.dart';
import 'package:witch_hunt_flutter/screens/confessions.dart';
import 'package:witch_hunt_flutter/screens/phase_state.dart';

enum _Step { ready, closing, witches, witchesClosing, constable, waking }

/// The Night: the Witches choose a victim, then the Constable saves someone.
class NightScreen extends StatefulWidget {
  const NightScreen({super.key});

  static const routeName = '/night';

  @override
  State<NightScreen> createState() => _NightScreenState();
}

class _NightScreenState extends PhaseState<NightScreen> {
  static const Duration _witchesTime = Duration(seconds: 30);
  static const Duration _constableTime = Duration(seconds: 15);

  _Step step = _Step.ready;
  Player? victim;
  Player? saved;

  Future<void> start() async {
    startWind();
    setState(() => step = _Step.closing);
    await narrator.sayAndPause(Line.closeEyes);
    if (!mounted) return;
    setState(() => step = _Step.witches);
    await narrator.say(Line.chooseVictim);
    if (mounted && step == _Step.witches) setState(() => isTiming = true);
  }

  Future<void> finishWitches() async {
    if (step != _Step.witches || victim == null) return;
    isTiming = false;
    narrator.hush();
    if (!context.read<Game>().hasConstable) {
      return wakeEveryone(after: Line.witchesClose);
    }

    setState(() => step = _Step.witchesClosing);
    await narrator.sayAndPause(Line.witchesClose);
    if (!mounted) return;
    setState(() => step = _Step.constable);
    await narrator.say(Line.constableOpen);
    if (mounted && step == _Step.constable) setState(() => isTiming = true);
  }

  Future<void> wakeEveryone({required Line after}) async {
    if (step == _Step.waking) return;
    isTiming = false;
    // Saved before anything is said, so that closing the app can't lose it.
    context.read<Game>().startConfessions(victim: victim!, saved: saved);
    narrator.hush();
    setState(() => step = _Step.waking);
    await narrator.sayAndPause(after);
    await narrator.say(Line.confess);
    device.stopWind();
    if (!mounted) return;
    setState(() => step = _Step.ready);
  }

  @override
  Widget build(BuildContext context) {
    final Game game = context.watch<Game>();
    final Attack? attack = game.attack;

    if (step == _Step.ready && attack != null) {
      return Confessions(attack: attack);
    }

    return switch (step) {
      _Step.ready => PhasePage(
        cut: Woodcut.moon,
        title: 'Night',
        words: 'Lay this where everyone can reach it.',
        canLeave: true,
        aboveButton: const WindSwitch(),
        button: PrintedButton(label: 'Begin', onPressed: start),
      ),
      _Step.closing => const PhasePage(
        cut: Woodcut.eyeClosed,
        title: 'Close Your Eyes',
        words: 'All of you.',
      ),
      _Step.witches => PhasePage(
        cut: Woodcut.skull,
        title: 'Witches',
        words: 'Who dies tonight?',
        choices: NightChoices(
          players: game.players,
          picked: victim,
          color: Salem.darkBlood,
          onPick: (player) => setState(() => victim = player),
        ),
        aboveButton: Fuse(
          key: const ValueKey('witches'),
          time: _witchesTime,
          isLit: isTiming,
          onBurnt: finishWitches,
        ),
        button: PrintedButton(
          label: victim == null ? 'Choose together' : 'Kill ${victim!.name}',
          color: Salem.darkBlood,
          onPressed: victim == null ? null : finishWitches,
        ),
      ),
      _Step.witchesClosing => const PhasePage(
        cut: Woodcut.eyeClosed,
        title: 'Witches, Sleep',
        words: 'The Constable will wake in a moment.',
      ),
      _Step.constable => PhasePage(
        cut: Woodcut.gavel,
        title: 'Constable',
        words: 'Who gets the Gavel? Not yourself.',
        choices: NightChoices(
          players: game.players,
          picked: saved,
          color: Salem.darkBrass,
          onPick: (player) => setState(() => saved = player),
        ),
        // Works without a choice, and when time runs out, so that the night
        // can't get stuck if the Constable turns out to be gone.
        aboveButton: Fuse(
          key: const ValueKey('constable'),
          time: _constableTime,
          isLit: isTiming,
          onBurnt: () => wakeEveryone(after: Line.constableClose),
        ),
        button: PrintedButton(
          label: saved == null ? 'Save nobody' : 'Save ${saved!.name}',
          color: saved == null ? null : Salem.darkBrass,
          onPressed: () => wakeEveryone(after: Line.constableClose),
        ),
      ),
      _Step.waking => const PhasePage(
        cut: Woodcut.eyeClosed,
        title: 'Hush',
        words: 'Morning is almost here.',
      ),
    };
  }
}
