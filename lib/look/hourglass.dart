import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:witch_hunt_flutter/look/salem.dart';

/// An hourglass with [left] of its sand still to fall, from 1 to 0.
class Hourglass extends StatelessWidget {
  const Hourglass({super.key, required this.left, this.height = 200});

  final double left;
  final double height;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(height * .62, height),
    painter: _HourglassPainter(left.clamp(0, 1)),
  );
}

class _HourglassPainter extends CustomPainter {
  _HourglassPainter(this.left);

  final double left;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 124, size.height / 200);
    final Paint ink = Paint()..color = Salem.ink;
    final Paint line = Paint()
      ..color = Salem.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    final Paint sand = Paint()..color = Salem.blood;

    final Path glass = Path()
      ..moveTo(26, 20)
      ..cubicTo(26, 66, 58, 82, 58, 100)
      ..cubicTo(58, 118, 26, 134, 26, 180)
      ..lineTo(98, 180)
      ..cubicTo(98, 134, 66, 118, 66, 100)
      ..cubicTo(66, 82, 98, 66, 98, 20)
      ..close();

    canvas
      ..drawPath(glass, Paint()..color = const Color(0x55F1E5C6))
      ..save()
      ..clipPath(glass);

    // Sand sinks in the middle above, and heaps in the middle below.
    if (left > 0) {
      final double top = 98 - 66 * pow(left, .62).toDouble();
      final double dip = min(9, (98 - top) * .4);
      canvas
        ..drawPath(
          Path()
            ..moveTo(20, top)
            ..quadraticBezierTo(62, top + dip * 2, 104, top)
            ..lineTo(104, 100)
            ..lineTo(20, 100)
            ..close(),
          sand,
        )
        ..drawRect(const Rect.fromLTRB(61, 96, 63, 182), sand);
    }
    final double heap = 182 - 62 * pow(1 - left, .62).toDouble();
    canvas
      ..drawPath(
        Path()
          ..moveTo(14, min(184, heap + 14))
          ..quadraticBezierTo(62, heap - 12, 110, min(184, heap + 14))
          ..lineTo(110, 184)
          ..lineTo(14, 184)
          ..close(),
        left == 1 ? (Paint()..color = const Color(0x00000000)) : sand,
      )
      ..restore()
      ..drawPath(glass, line);

    // The frame: two turned plates and two posts.
    for (final double y in const [6, 180]) {
      canvas
        ..drawRRect(
          RRect.fromLTRBR(8, y, 116, y + 14, const Radius.circular(3)),
          ink,
        )
        ..drawLine(
          Offset(16, y + 7),
          Offset(108, y + 7),
          Paint()
            ..color = Salem.parchment
            ..strokeWidth = 1.4,
        );
    }
    for (final double x in const [15, 109]) {
      canvas
        ..drawLine(Offset(x, 20), Offset(x, 180), line..strokeWidth = 3.6)
        ..drawCircle(Offset(x, 100), 4.4, ink)
        ..drawCircle(Offset(x, 60), 3, ink)
        ..drawCircle(Offset(x, 140), 3, ink);
    }
    // Light on the glass.
    canvas.drawPath(
      Path()
        ..moveTo(34, 32)
        ..quadraticBezierTo(36, 56, 48, 72),
      line
        ..strokeWidth = 1.6
        ..color = Salem.ink.withValues(alpha: .5),
    );
  }

  @override
  bool shouldRepaint(_HourglassPainter old) => old.left != left;
}
