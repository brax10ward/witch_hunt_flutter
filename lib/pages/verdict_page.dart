import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:witch_hunt_flutter/game/player.dart';
import 'package:witch_hunt_flutter/look/backgrounds.dart';
import 'package:witch_hunt_flutter/look/printed_button.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/look/woodcut.dart';
import 'package:witch_hunt_flutter/table/game_table.dart';
import 'package:witch_hunt_flutter/table/host_table.dart';
import 'package:witch_hunt_flutter/table/scene.dart';

/// Turns over the Kill card to show who the Witches chose, and whether they
/// live.
class VerdictPage extends StatefulWidget {
  const VerdictPage({
    super.key,
    required this.table,
    required this.host,
    required this.scene,
  });

  final GameTable table;
  final HostTable? host;
  final VerdictScene scene;

  @override
  State<VerdictPage> createState() => _VerdictPageState();
}

class _VerdictPageState extends State<VerdictPage>
    with SingleTickerProviderStateMixin {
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
    return AnnotatedRegion(
      value: Salem.nightStatusBar,
      child: Theme(
        data: Salem.dark,
        child: Scaffold(
          backgroundColor: Salem.night,
          body: SafeArea(
            minimum: const EdgeInsets.all(28),
            child: Center(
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
                            Visibility.maintain(
                              visible: !isFaceDown,
                              child: face!,
                            ),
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
        ),
      ),
    );
  }

  Widget _face(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final HostTable? host = widget.host;
    final Fate result = widget.scene.fate;
    final Player? victim = widget.table.town.find(widget.scene.victimId);
    final bool isMe = victim != null && victim == widget.table.me;
    final (Woodcut cut, String reason) = switch (result) {
      Fate.dead => (Woodcut.skull, 'Turn over all of their Tryal cards.'),
      Fate.gavel => (Woodcut.gavel, 'The Constable’s Gavel saved them.'),
      Fate.spared => (Woodcut.sun, 'They confessed, or have Asylum.'),
      Fate.corrected => (Woodcut.sun, 'The table says so.'),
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
            isMe ? 'You' : victim?.name ?? 'Nobody',
            style: text.displayMedium!.copyWith(color: Salem.bone),
          ),
        ),
        Text(
          result.isDead
              ? (isMe ? 'are dead' : 'is dead')
              : (isMe ? 'live' : 'lives'),
          style: text.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(reason, style: text.bodyLarge, textAlign: TextAlign.center),
        const SizedBox(height: 22),
        if (host != null) ...[
          PrintedButton(
            label: 'Back to Town',
            color: result.isDead ? Salem.darkBlood : null,
            onPressed: host.acceptVerdict,
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Salem.dimBone),
            onPressed: host.correctVerdict,
            child: Text(result.isDead ? 'No, they live' : 'No, they are dead'),
          ),
        ],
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
