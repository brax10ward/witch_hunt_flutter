import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:witch_hunt_flutter/look/salem.dart';

/// A page of old paper, darker towards its edges.
class Parchment extends StatelessWidget {
  const Parchment({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Salem.day,
      child: _Stock(
        color: Salem.parchment,
        texture: 'parchment',
        edge: const Color(0x8C5A3A14),
        statusBar: const SystemUiOverlayStyle(
          statusBarColor: Salem.parchmentEdge,
          statusBarBrightness: Brightness.light,
          statusBarIconBrightness: Brightness.dark,
        ),
        child: child,
      ),
    );
  }
}

/// The face of one of the game's black cards, with a printed border.
class BlackCard extends StatelessWidget {
  const BlackCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Salem.dark,
      child: _Stock(
        color: Salem.night,
        texture: 'card',
        edge: const Color(0xB3000000),
        statusBar: Salem.nightStatusBar,
        child: SafeArea(
          minimum: const EdgeInsets.all(12),
          child: CustomPaint(
            painter: const CardBorder(color: Salem.faintBone),
            child: Padding(padding: const EdgeInsets.all(18), child: child),
          ),
        ),
      ),
    );
  }
}

class _Stock extends StatelessWidget {
  const _Stock({
    required this.color,
    required this.texture,
    required this.edge,
    required this.statusBar,
    required this.child,
  });

  final Color color;
  final String texture;
  final Color edge;
  final SystemUiOverlayStyle statusBar;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        image: DecorationImage(
          image: AssetImage('assets/textures/$texture.webp'),
          repeat: ImageRepeat.repeat,
          scale: 1.5,
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            radius: 1.05,
            colors: [edge.withAlpha(0), edge.withAlpha(0), edge],
            stops: const [0, .62, 1],
          ),
        ),
        child: AnnotatedRegion(value: statusBar, child: child),
      ),
    );
  }
}

/// A double rule with the corners cut in, as on an old printed card.
class CardBorder extends CustomPainter {
  const CardBorder({required this.color, this.corner = 14, this.gap = 4});

  final Color color;
  final double corner;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke;
    final Rect outer = Offset.zero & size;
    canvas
      ..drawPath(_frame(outer, corner), line..strokeWidth = 1.6)
      ..drawPath(_frame(outer.deflate(gap), corner), line..strokeWidth = .7);
  }

  static Path _frame(Rect r, double c) {
    final Radius radius = Radius.circular(c);
    return Path()
      ..moveTo(r.left + c, r.top)
      ..lineTo(r.right - c, r.top)
      ..arcToPoint(Offset(r.right, r.top + c), radius: radius, clockwise: false)
      ..lineTo(r.right, r.bottom - c)
      ..arcToPoint(
        Offset(r.right - c, r.bottom),
        radius: radius,
        clockwise: false,
      )
      ..lineTo(r.left + c, r.bottom)
      ..arcToPoint(
        Offset(r.left, r.bottom - c),
        radius: radius,
        clockwise: false,
      )
      ..lineTo(r.left, r.top + c)
      ..arcToPoint(Offset(r.left + c, r.top), radius: radius, clockwise: false)
      ..close();
  }

  @override
  bool shouldRepaint(CardBorder old) =>
      old.color != color || old.corner != corner || old.gap != gap;
}
