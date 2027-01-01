import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/look/woodcut.dart';
import 'package:witch_hunt_flutter/pages/scene_pages.dart';
import 'package:witch_hunt_flutter/pages/town_page.dart';
import 'package:witch_hunt_flutter/screens/new_game.dart';
import 'package:witch_hunt_flutter/screens/phones_screen.dart';
import 'package:witch_hunt_flutter/screens/players_screen.dart';
import 'package:witch_hunt_flutter/screens/rules_screen.dart';
import 'package:witch_hunt_flutter/table/host_table.dart';
import 'package:witch_hunt_flutter/table/open_table.dart';
import 'package:witch_hunt_flutter/table/scene.dart';

/// The table on the phone that runs the game.
class TableScreen extends StatelessWidget {
  const TableScreen({super.key});

  static const routeName = '/town';

  @override
  Widget build(BuildContext context) {
    final HostTable table = context.watch<HostTable>();
    final OpenTable phones = context.watch<OpenTable>();
    void open(String routeName) => Navigator.of(context).pushNamed(routeName);

    return PopScope(
      // Going back in the middle of a night leads to the town, not the cover.
      canPop: table.scene is TownScene,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) table.leave();
      },
      child: ScenePages(
        table: table,
        corners: [
          Corner(
            cut: Woodcut.moon,
            label: 'Cover',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const Spacer(),
          if (table.town.hasBegun)
            Corner(
              cut: Woodcut.sun,
              label: 'New game',
              onPressed: () => startNewGame(context),
            ),
          Corner(
            cut: Woodcut.bell,
            label: switch (phones.present.length) {
              0 => 'Phones',
              1 => '1 phone',
              final n => '$n phones',
            },
            onPressed: () => open(PhonesScreen.routeName),
          ),
          Corner(
            cut: Woodcut.quill,
            label: 'Names',
            onPressed: () => open(PlayersScreen.routeName),
          ),
          Corner(
            cut: Woodcut.book,
            label: 'Rules',
            onPressed: () => open(RulesScreen.routeName),
          ),
        ],
      ),
    );
  }
}
