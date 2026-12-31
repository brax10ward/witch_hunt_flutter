import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:witch_hunt_flutter/game/attack.dart';
import 'package:witch_hunt_flutter/look/backgrounds.dart';
import 'package:witch_hunt_flutter/look/printed_button.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/look/woodcut.dart';

/// Turns over the Kill card to show who the Witches chose, and whether they
/// live. Closes with whether the victim died.
class Verdict extends StatefulWidget {
  const Verdict({super.key, required this.attack});

  final Attack attack;

  @override
  State<Verdict> createState() => _VerdictState();
}

class _VerdictState extends State<Verdict> with SingleTickerProviderStateMixin {
  late final AnimationController turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  // Rests face-down for a moment first.
  late final Animation<double> _angle = Tween<double>(begin: pi, end: 0)
      .animate(
        CurvedAnimation(
          parent: turn,
          curve: const Interval(.45, 1, curve: Curves.easeInOutCubic),
        ),
      );

  /// Set when the table disagrees with the app.
  bool? _correction;

  bool get isKilled => _correction ?? widget.attack.isDeadly;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      turn.value = 1;
    } else if (turn.isDismissed) {
      turn.forward();
    }
  }

  @override
  void dispose() {
    turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Theme(
        data: Salem.dark,
        child: Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: SingleChildScrollView(
              child: AnimatedBuilder(
                animation: _angle,
                // Built once, so that both sides of the card are the same size.
                child: _Card(child: Builder(builder: _face)),
                builder: (_, face) {
                  final bool isFaceDown = _angle.value > pi / 2;
                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, .0011)
                      ..rotateY(_angle.value),
                    child: Stack(
                      children: [
                        Visibility.maintain(visible: !isFaceDown, child: face!),
                        if (isFaceDown)
                          const Positioned.fill(
                            child: _Card(
                              child: Center(
                                child: Print(
                                  Woodcut.moon,
                                  height: 120,
                                  color: Salem.faintBone,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _face(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Attack attack = widget.attack;
    final (Woodcut cut, String fate, String reason) = switch (isKilled) {
      true => (Woodcut.skull, 'is dead', 'Turn over all of their Tryal cards.'),
      false when attack.stoppedByConstable => (
        Woodcut.gavel,
        'lives',
        'The Constable’s Gavel saved them.',
      ),
      false => (
        Woodcut.sun,
        'lives',
        attack.isDeadly
            ? 'The table says so.'
            : 'They confessed, or have Asylum.',
      ),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CandlelitPrint(cut, height: 96),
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
        Text(fate, style: text.headlineMedium),
        const SizedBox(height: 8),
        Text(reason, style: text.bodyLarge, textAlign: TextAlign.center),
        const SizedBox(height: 22),
        PrintedButton(
          label: 'Back to Town',
          color: isKilled ? Salem.darkBlood : null,
          onPressed: () => Navigator.of(context).pop(isKilled),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: Salem.dimBone),
          onPressed: () => setState(() => _correction = !isKilled),
          child: Text(isKilled ? 'No, they live' : 'No, they are dead'),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Salem.night,
        borderRadius: BorderRadius.all(Radius.circular(12)),
        image: DecorationImage(
          image: AssetImage('assets/textures/card.webp'),
          repeat: ImageRepeat.repeat,
          scale: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: CustomPaint(
          painter: const CardBorder(color: Salem.faintBone),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 14),
            child: child,
          ),
        ),
      ),
    );
  }
}
