import 'dart:async';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/game/attack.dart';
import 'package:witch_hunt_flutter/game/game.dart';

/// Counts down the time to confess, then asks what became of the victim.
class Confessions extends StatefulWidget {
  const Confessions({super.key, required this.attack});

  static const int seconds = 45;

  final Attack attack;

  @override
  State<Confessions> createState() => _ConfessionsState();
}

class _ConfessionsState extends State<Confessions> {
  late final Timer timer;
  int secondsLeft = Confessions.seconds;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => secondsLeft--);
      if (secondsLeft == 0) showVerdict();
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  void showVerdict() {
    // From here on the verdict is asked for once, by whichever came first: the
    // button or the end of the countdown.
    timer.cancel();
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Verdict(attack: widget.attack),
    );
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Column(
            children: [
              AutoSizeText(
                'The Constable saved:',
                style: textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 15),
              AutoSizeText(
                widget.attack.saved?.name ?? 'Nobody',
                style: textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
          Column(
            children: [
              AutoSizeText(
                'Time left to confess:',
                style: textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Text(
                  secondsLeft == 1 ? '1 second' : '$secondsLeft seconds',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 30,
                  ),
                ),
              ),
              const SizedBox(height: 15),
              TextButton(
                onPressed: showVerdict,
                child: const Text('Everyone confessed already'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class Verdict extends StatelessWidget {
  const Verdict({super.key, required this.attack});

  final Attack attack;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    void finish({required bool isKilled}) {
      Navigator.of(context).pop();
      context.read<Game>().finishNight(isKilled: isKilled);
    }

    return AlertDialog(
      title: const Text('The witches tried to kill:'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            attack.victim.name,
            style: textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 15),
          Text(
            attack.stoppedByConstable
                ? 'The Constable saved them!'
                : 'They live if they confessed or have Asylum.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
      actions: [
        if (attack.stoppedByConstable)
          TextButton(
            onPressed: () => finish(isKilled: false),
            child: const Text('Continue'),
          )
        else ...[
          TextButton(
            onPressed: () => finish(isKilled: false),
            child: const Text(
              'They are saved!',
              style: TextStyle(color: Colors.green),
            ),
          ),
          TextButton(
            onPressed: () => finish(isKilled: true),
            child: const Text(
              'They are dead!',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ],
    );
  }
}
