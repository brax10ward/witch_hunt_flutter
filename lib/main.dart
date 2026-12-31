import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/drawer.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/game/game_store.dart';
import 'package:witch_hunt_flutter/narrator.dart';
import 'package:witch_hunt_flutter/screens/black_cat_phase_screen.dart';
import 'package:witch_hunt_flutter/screens/night_phase_screen.dart';
import 'package:witch_hunt_flutter/screens/players_screen.dart';
import 'package:witch_hunt_flutter/screens/rules_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final Game game = await Game.load(GameStore());

  runApp(
    MultiProvider(
      providers: [
        Provider(create: (_) => Narrator()),
        ChangeNotifierProvider.value(value: game),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Witch Hunt',
      theme: ThemeData(primarySwatch: Colors.brown, useMaterial3: false),
      home: const HomeScreen(),
      routes: {
        BlackCatPhaseScreen.routeName: (context) => const BlackCatPhaseScreen(),
        NightPhaseScreen.routeName: (context) => const NightPhaseScreen(),
        PlayersScreen.routeName: (context) => const PlayersScreen(),
        RulesScreen.routeName: (context) => const RulesScreen(),
      },
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final Game game = context.watch<Game>();
    final (String label, String routeName) = game.attack != null
        ? ('Finish the Night', NightPhaseScreen.routeName)
        : game.players.isNotEmpty
        ? ('Continue the Game', PlayersScreen.routeName)
        : ('Add Players', PlayersScreen.routeName);

    return Scaffold(
      appBar: AppBar(title: const Text('Salem 1692')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(
              'Ready to hunt for some witches?',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pushNamed(routeName),
              child: Text(label),
            ),
          ],
        ),
      ),
      drawer: const MainDrawer(),
    );
  }
}
