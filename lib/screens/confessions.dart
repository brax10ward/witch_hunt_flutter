import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/game/attack.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/look/backgrounds.dart';
import 'package:witch_hunt_flutter/look/hourglass.dart';
import 'package:witch_hunt_flutter/look/printed_button.dart';
import 'package:witch_hunt_flutter/look/roomy.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/look/woodcut.dart';

/// The time to confess, then what became of the victim.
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
    // From here on the verdict is asked for once, by whichever came first: the
    // button or the end of the countdown.
    sand.stop();
    final bool? isKilled = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0xD90E0C0A),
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
          minimum: const EdgeInsets.fromLTRB(24, 16, 24, 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Roomy(height: 540, child: Builder(builder: _page)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _page(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final String? saved = widget.attack.saved?.name;

    return Column(
      children: [
        const Spacer(),
        Text('Confess', style: text.displayMedium),
        const Print(Woodcut.ornament, height: 24, color: Salem.fadedInk),
        const SizedBox(height: 6),
        Text(
          'Turn over one of your own Tryal cards, and you can’t be killed tonight.',
          style: text.bodyLarge!.copyWith(fontStyle: FontStyle.italic),
          textAlign: TextAlign.center,
        ),
        const Spacer(),
        AnimatedBuilder(
          animation: sand,
          builder: (_, _) {
            final int seconds = (Confessions.time.inSeconds * (1 - sand.value))
                .ceil();
            return Column(
              children: [
                Hourglass(left: 1 - sand.value, height: 210),
                const SizedBox(height: 14),
                Text(
                  seconds == 1 ? '1 second' : '$seconds seconds',
                  style: text.titleLarge,
                ),
              ],
            );
          },
        ),
        const Spacer(),
        if (saved != null)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Print(Woodcut.gavel, height: 32),
              const SizedBox(width: 10),
              Flexible(
                child: Text('$saved has the Gavel.', style: text.bodyLarge),
              ),
            ],
          ),
        const SizedBox(height: 14),
        PrintedButton(label: 'Everyone Has Confessed', onPressed: showVerdict),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: Salem.ink),
          onPressed: context.read<Game>().restartNight,
          child: const Text('Start the night over'),
        ),
      ],
    );
  }
}

/// Turns over the Kill card. Closes with whether the victim died.
class Verdict extends StatelessWidget {
  const Verdict({super.key, required this.attack});

  final Attack attack;

  @override
  Widget build(BuildContext context) {
    void finish({required bool isKilled}) =>
        Navigator.of(context).pop(isKilled);

    return PopScope(
      canPop: false,
      child: Theme(
        data: Salem.dark,
        child: Dialog(
          backgroundColor: Salem.night,
          insetPadding: const EdgeInsets.all(28),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: CustomPaint(
                  painter: const CardBorder(color: Salem.faintBone),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
                    child: Builder(
                      builder: (context) => _card(context, finish),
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

  Widget _card(
    BuildContext context,
    void Function({required bool isKilled}) finish,
  ) {
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CandlelitPrint(
          attack.stoppedByConstable ? Woodcut.gavel : Woodcut.skull,
          height: 92,
        ),
        const SizedBox(height: 18),
        Text(
          'The Witches came for',
          style: text.bodyLarge!.copyWith(fontStyle: FontStyle.italic),
        ),
        FittedBox(
          child: Text(
            attack.victim.name,
            style: text.displayMedium!.copyWith(color: Salem.bone),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          attack.stoppedByConstable
              ? 'The Constable’s Gavel saved them.'
              : 'They live if they confessed or have Asylum.',
          style: text.bodyLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 22),
        if (attack.stoppedByConstable)
          PrintedButton(
            label: 'Back to Town',
            onPressed: () => finish(isKilled: false),
          )
        else ...[
          PrintedButton(
            label: 'They Are Dead',
            color: Salem.darkBlood,
            onPressed: () => finish(isKilled: true),
          ),
          const SizedBox(height: 10),
          PrintedButton(
            label: 'They Live',
            onPressed: () => finish(isKilled: false),
          ),
        ],
      ],
    );
  }
}
