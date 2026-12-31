import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/game/player.dart';
import 'package:witch_hunt_flutter/look/phase_page.dart';
import 'package:witch_hunt_flutter/look/printed_button.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/look/woodcut.dart';
import 'package:witch_hunt_flutter/narration/line.dart';
import 'package:witch_hunt_flutter/narration/narrator.dart';
import 'package:witch_hunt_flutter/narration/pace.dart';

enum _Step { ready, closing, choosing, waking, revealed }

/// The Dawn: the Witches give someone the Black Cat.
class DawnScreen extends StatefulWidget {
  const DawnScreen({super.key});

  static const routeName = '/dawn';

  @override
  State<DawnScreen> createState() => _DawnScreenState();
}

class _DawnScreenState extends State<DawnScreen> {
  late final Narrator narrator;
  _Step step = _Step.ready;
  Player? picked;

  @override
  void initState() {
    super.initState();
    narrator = context.read<Narrator>();
  }

  @override
  void dispose() {
    narrator.hush();
    super.dispose();
  }

  Future<void> start() async {
    setState(() => step = _Step.closing);
    await narrator.sayAndPause(Line.closeEyes);
    if (!mounted) return;
    setState(() => step = _Step.choosing);
    await narrator.say(Line.giveBlackCat);
  }

  Future<void> finish() async {
    // Saved before anything is said, so that closing the app can't lose it.
    context.read<Game>().finishDawn(picked!);
    narrator.hush();
    setState(() => step = _Step.waking);
    await narrator.sayAndPause(Line.witchesClose);
    await narrator.say(Line.openEyes);
    if (!mounted) return;
    setState(() => step = _Step.revealed);
  }

  @override
  Widget build(BuildContext context) {
    final Game game = context.watch<Game>();

    return switch (step) {
      _Step.ready => PhasePage(
        cut: Woodcut.sun,
        title: 'Dawn',
        words: 'Look at your Tryal cards. Then lay this where everyone can reach it.',
        canLeave: true,
        button: PrintedButton(label: 'Begin', onPressed: start),
      ),
      _Step.closing => const PhasePage(
        cut: Woodcut.eyeClosed,
        title: 'Close Your Eyes',
        words: 'All of you.',
      ),
      _Step.choosing => PhasePage(
        cut: Woodcut.cat,
        title: 'Witches',
        words: 'Who gets the Black Cat?',
        choices: NightChoices(
          players: game.players,
          picked: picked,
          color: Salem.darkBlood,
          onPick: (player) => setState(() => picked = player),
        ),
        button: PrintedButton(
          label: picked == null ? 'Choose together' : 'Give to ${picked!.name}',
          color: Salem.darkBlood,
          onPressed: picked == null ? null : finish,
        ),
      ),
      _Step.waking => const PhasePage(
        cut: Woodcut.eyeClosed,
        title: 'Witches, Sleep',
        words: 'The others will wake in a moment.',
      ),
      _Step.revealed => PhasePage(
        cut: Woodcut.cat,
        title: game.blackCat?.name ?? 'Nobody',
        words: 'has the Black Cat, and goes first.',
        button: PrintedButton(
          label: 'To the Town',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
    };
  }
}
