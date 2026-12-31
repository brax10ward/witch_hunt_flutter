import 'package:material_ui/material_ui.dart';

/// The app's pictures, printed in one colour of ink.
enum Woodcut {
  bell,
  book,
  cat,
  eyeClosed('eye_closed'),
  eyeOpen('eye_open'),
  gavel,
  moon,
  ornament,
  quill,
  skull,
  sun;

  const Woodcut([this._file]);

  final String? _file;

  String get asset => 'assets/art/${_file ?? name}.webp';

  /// The picture's width for its height.
  double get aspect => switch (this) {
    ornament => 6,
    skull => 204 / 120,
    _ => 1,
  };
}

/// Prints a [Woodcut] in the colour of the text around it.
class Print extends StatelessWidget {
  const Print(this.cut, {super.key, this.height = 24, this.color, this.label});

  final Woodcut cut;
  final double height;
  final Color? color;

  /// What a screen reader says. Leave it out for decoration.
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      cut.asset,
      height: height,
      width: height * cut.aspect,
      color: color ?? Theme.of(context).colorScheme.onSurface,
      colorBlendMode: BlendMode.srcIn,
      filterQuality: FilterQuality.medium,
      semanticLabel: label,
      excludeFromSemantics: label == null,
    );
  }
}

/// A picture by candlelight: a warm glow that wavers behind it.
class CandlelitPrint extends StatefulWidget {
  const CandlelitPrint(this.cut, {super.key, required this.height});

  final Woodcut cut;
  final double height;

  @override
  State<CandlelitPrint> createState() => _CandlelitPrintState();
}

class _CandlelitPrintState extends State<CandlelitPrint>
    with SingleTickerProviderStateMixin {
  late final AnimationController flame = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 5200),
  );

  // A flicker that doesn't look like a pulse: small, uneven dips.
  static final Animatable<double> _flicker = TweenSequence([
    for (final (double from, double to, double time) in const [
      (.80, .95, 14),
      (.95, .72, 6),
      (.72, .90, 9),
      (.90, .84, 18),
      (.84, 1.0, 11),
      (1.0, .78, 5),
      (.78, .92, 12),
      (.92, .80, 25),
    ])
      TweenSequenceItem(
        tween: Tween(
          begin: from,
          end: to,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: time,
      ),
  ]);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      flame.stop();
    } else if (!flame.isAnimating) {
      flame.repeat();
    }
  }

  @override
  void dispose() {
    flame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _Glow(_flicker.animate(flame)),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 700),
        child: Print(
          widget.cut,
          key: ValueKey(widget.cut),
          height: widget.height,
        ),
      ),
    );
  }
}

class _Glow extends CustomPainter {
  _Glow(this.strength) : super(repaint: strength);

  final Animation<double> strength;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = strength.value;
    final Rect area = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.height * (1.25 + .12 * s),
    );
    canvas.drawRect(
      area,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Color.fromRGBO(224, 138, 52, .26 * s),
            Color.fromRGBO(190, 92, 30, .10 * s),
            const Color(0x00000000),
          ],
          stops: const [0, .45, 1],
        ).createShader(area),
    );
  }

  @override
  bool shouldRepaint(_Glow old) => old.strength != strength;
}
