import 'package:material_ui/material_ui.dart';
import 'package:witch_hunt_flutter/table/scene.dart';

/// Rebuilds as a [Countdown] runs out, with how much has passed from 0 to 1.
/// Without a countdown, no time passes.
class RunningOut extends StatefulWidget {
  const RunningOut({super.key, required this.countdown, required this.builder});

  final Countdown? countdown;
  final Widget Function(BuildContext context, Animation<double> passed) builder;

  @override
  State<RunningOut> createState() => _RunningOutState();
}

class _RunningOutState extends State<RunningOut>
    with SingleTickerProviderStateMixin {
  late final AnimationController passed = AnimationController(
    vsync: this,
    // The countdown is part of the game, not decoration.
    animationBehavior: AnimationBehavior.preserve,
  );

  @override
  void initState() {
    super.initState();
    _follow();
  }

  @override
  void didUpdateWidget(RunningOut old) {
    super.didUpdateWidget(old);
    final Countdown? before = old.countdown, now = widget.countdown;
    if (identical(before, now)) return;
    // Another phone's countdown arrives a little differently every time. Small
    // differences would only make it jump.
    if (before != null &&
        now != null &&
        before.total == now.total &&
        now.endsAt.difference(before.endsAt).abs() <
            const Duration(milliseconds: 700)) {
      return;
    }
    _follow();
  }

  void _follow() {
    final Countdown? countdown = widget.countdown;
    if (countdown == null) {
      passed.value = 0;
      return;
    }
    passed
      ..duration = countdown.total
      ..forward(from: countdown.passed.clamp(0, 1));
  }

  @override
  void dispose() {
    passed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, passed);
}
