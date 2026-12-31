import 'package:material_ui/material_ui.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/pages/confessions_page.dart';
import 'package:witch_hunt_flutter/pages/phase_page.dart';
import 'package:witch_hunt_flutter/pages/town_page.dart';
import 'package:witch_hunt_flutter/pages/verdict_page.dart';
import 'package:witch_hunt_flutter/table/game_table.dart';
import 'package:witch_hunt_flutter/table/host_table.dart';
import 'package:witch_hunt_flutter/table/scene.dart';

/// Shows what the table is looking at. This is the same on every phone, except
/// that only the host has the buttons that run the game.
class ScenePages extends StatelessWidget {
  const ScenePages({super.key, required this.table, required this.corners});

  final GameTable table;

  /// What's at the top of the town, which differs between phones.
  final List<Widget> corners;

  @override
  Widget build(BuildContext context) {
    final GameTable table = this.table;
    final HostTable? host = table is HostTable ? table : null;

    return ColoredBox(
      color: Salem.night,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 520),
        reverseDuration: const Duration(milliseconds: 380),
        layoutBuilder: (child, leaving) =>
            Stack(fit: StackFit.expand, children: [...leaving, ?child]),
        child: switch (table.scene) {
          TownScene() => TownPage(
            key: const ValueKey('town'),
            table: table,
            host: host,
            corners: corners,
          ),
          final PhaseScene scene => PhasePage(
            key: ValueKey(scene.phase),
            table: table,
            host: host,
            scene: scene,
          ),
          final ConfessionScene scene => ConfessionsPage(
            key: const ValueKey('confessions'),
            table: table,
            host: host,
            scene: scene,
          ),
          final VerdictScene scene => VerdictPage(
            key: const ValueKey('verdict'),
            table: table,
            host: host,
            scene: scene,
          ),
        },
      ),
    );
  }
}
