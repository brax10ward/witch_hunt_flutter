import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/screens/black_cat_phase_screen.dart';
import 'package:witch_hunt_flutter/screens/night_phase_screen.dart';
import 'package:witch_hunt_flutter/screens/players_screen.dart';
import 'package:witch_hunt_flutter/screens/rules_screen.dart';

/// Closes the menu and opens a screen in place of the current one, so that a
/// screen that was left can't keep running underneath.
void openScreen(BuildContext context, String routeName) {
  Navigator.of(context)
    ..pop()
    ..pushNamedAndRemoveUntil(routeName, (route) => route.isFirst);
}

class MainDrawer extends StatelessWidget {
  const MainDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.brown,
      child: ListView(
        children: [
          const SizedBox(height: 48),
          const MenuItem(
            icon: Icons.people,
            title: 'Players',
            routeName: PlayersScreen.routeName,
          ),
          const SizedBox(height: 16),
          const MenuItem(
            icon: Icons.person,
            title: 'Black Cat Phase',
            routeName: BlackCatPhaseScreen.routeName,
          ),
          const SizedBox(height: 16),
          const MenuItem(
            icon: Icons.nightlight,
            title: 'Night Phase',
            routeName: NightPhaseScreen.routeName,
          ),
          const SizedBox(height: 16),
          const MenuItem(
            icon: Icons.article_rounded,
            title: 'Rules',
            routeName: RulesScreen.routeName,
          ),
          const SizedBox(height: 200),
          const Divider(height: 1, thickness: 2),
          ListTile(
            leading: const Icon(CupertinoIcons.refresh_bold),
            onTap: () {
              context.read<Game>().reset();
              openScreen(context, PlayersScreen.routeName);
            },
            title: const Text('New Game'),
          ),
        ],
      ),
    );
  }
}

class MenuItem extends StatelessWidget {
  const MenuItem({
    super.key,
    required this.icon,
    required this.title,
    required this.routeName,
  });

  final IconData icon;
  final String title;
  final String routeName;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      onTap: () => openScreen(context, routeName),
      title: Text(title),
    );
  }
}
