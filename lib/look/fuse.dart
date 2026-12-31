import 'package:material_ui/material_ui.dart';
import 'package:witch_hunt_flutter/look/running_out.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/table/scene.dart';

/// A fuse that burns away as time runs out. It's dim, and it makes no sound.
class Fuse extends StatelessWidget {
  const Fuse({super.key, required this.countdown});

  /// It isn't lit until there's a countdown.
  final Countdown? countdown;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Time to choose',
      child: RunningOut(
        countdown: countdown,
        builder: (_, passed) => CustomPaint(
          size: const Size(double.infinity, 14),
          painter: _FusePainter(passed),
        ),
      ),
    );
  }
}

class _FusePainter extends CustomPainter {
  _FusePainter(this.burnt) : super(repaint: burnt);

  final Animation<double> burnt;

  @override
  void paint(Canvas canvas, Size size) {
    final double y = size.height / 2;
    final double tip = size.width * (1 - burnt.value);
    canvas
      ..drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()
          ..color = Salem.faintBone.withValues(alpha: .3)
          ..strokeWidth = 1,
      )
      ..drawLine(
        Offset(0, y),
        Offset(tip, y),
        Paint()
          ..color = Salem.dimBone
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
    if (burnt.value == 0 || burnt.value == 1) return;
    canvas
      ..drawCircle(
        Offset(tip, y),
        9,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0x88E09A3E), Color(0x00E09A3E)],
          ).createShader(Rect.fromCircle(center: Offset(tip, y), radius: 9)),
      )
      ..drawCircle(Offset(tip, y), 2.6, Paint()..color = Salem.ember);
  }

  @override
  bool shouldRepaint(_FusePainter old) => old.burnt != burnt;
}
