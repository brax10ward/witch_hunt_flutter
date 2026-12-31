import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/device/device.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/narration/narrator.dart';

/// What the Dawn and the Night have in common: a narrator, a screen that stays
/// on, and wind while eyes are closed. All of it ends when the page is left.
abstract class PhaseState<T extends StatefulWidget> extends State<T> {
  late final Narrator narrator;
  late final Device device;

  /// Whether the narrator has finished asking, so that time is running.
  bool isTiming = false;

  @override
  void initState() {
    super.initState();
    narrator = context.read<Narrator>();
    device = context.read<Device>()..keepAwake();
  }

  @override
  void dispose() {
    narrator.hush();
    device
      ..stopWind()
      ..letSleep();
    super.dispose();
  }

  void startWind() {
    if (context.read<Game>().hasWind) device.startWind();
  }
}

/// Turns the wind on or off, before a phase begins.
class WindSwitch extends StatelessWidget {
  const WindSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final Game game = context.watch<Game>();
    final TextTheme text = Theme.of(context).textTheme;

    return MergeSemantics(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Wind', style: text.titleMedium),
                Text('Hides the sound of moving.', style: text.bodySmall),
              ],
            ),
          ),
          Switch(
            value: game.hasWind,
            activeThumbColor: Salem.bone,
            activeTrackColor: Salem.darkBrass,
            inactiveThumbColor: Salem.faintBone,
            inactiveTrackColor: Colors.transparent,
            onChanged: (value) => game.hasWind = value,
          ),
        ],
      ),
    );
  }
}
