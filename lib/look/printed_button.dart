import 'package:material_ui/material_ui.dart';
import 'package:witch_hunt_flutter/look/backgrounds.dart';
import 'package:witch_hunt_flutter/look/salem.dart';

/// The main thing to do on a page: a wide block of ink with a printed border.
/// It's silent, so that nobody can hear when it's tapped.
class PrintedButton extends StatelessWidget {
  const PrintedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isNight = theme.brightness == Brightness.dark;
    final bool isOn = onPressed != null;
    final Color block = !isOn
        ? Colors.transparent
        : color ?? (isNight ? Salem.nightTile : Salem.blood);
    final Color letters = !isOn
        ? theme.colorScheme.onSurfaceVariant
        : isNight
        ? Salem.bone
        : Salem.slip;

    return Semantics(
      button: true,
      enabled: isOn,
      child: Material(
        color: block,
        shape: const BeveledRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          enableFeedback: false,
          onTap: onPressed,
          child: CustomPaint(
            painter: CardBorder(
              color: letters.withValues(alpha: isOn ? .75 : .45),
              corner: 7,
              gap: 3,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: 60,
                minWidth: double.infinity,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                child: Center(
                  widthFactor: 1,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: theme.textTheme.titleLarge!.copyWith(
                        color: letters,
                      ),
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
}
