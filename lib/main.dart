import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/device/device.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/game/game_store.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/narration/narrator.dart';
import 'package:witch_hunt_flutter/narration/phone_voice.dart';
import 'package:witch_hunt_flutter/narration/recorded_voice.dart';
import 'package:witch_hunt_flutter/screens/cover_screen.dart';
import 'package:witch_hunt_flutter/screens/dawn_screen.dart';
import 'package:witch_hunt_flutter/screens/night_screen.dart';
import 'package:witch_hunt_flutter/screens/players_screen.dart';
import 'package:witch_hunt_flutter/screens/rules_screen.dart';
import 'package:witch_hunt_flutter/screens/town_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'IM Fell fonts',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  final Game game = await Game.load(GameStore());

  runApp(
    MultiProvider(
      providers: [
        Provider(
          create: (_) => Narrator(voices: [RecordedVoice(), PhoneVoice()]),
          // Loading the recordings takes a moment, so it starts right away.
          lazy: false,
        ),
        Provider(create: (_) => Device(), lazy: false),
        ChangeNotifierProvider.value(value: game),
      ],
      child: const WitchHunt(),
    ),
  );
}

class WitchHunt extends StatelessWidget {
  const WitchHunt({super.key});

  static final Map<String, Widget> _pages = {
    CoverScreen.routeName: const CoverScreen(),
    TownScreen.routeName: const TownScreen(),
    PlayersScreen.routeName: const PlayersScreen(),
    DawnScreen.routeName: const DawnScreen(),
    NightScreen.routeName: const NightScreen(),
    RulesScreen.routeName: const RulesScreen(),
  };

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Witch Hunt',
      debugShowCheckedModeBanner: false,
      theme: Salem.day,
      color: Salem.night,
      onGenerateRoute: (settings) {
        final Widget page = _pages[settings.name] ?? const CoverScreen();
        return PageRouteBuilder<void>(
          settings: settings,
          transitionDuration: const Duration(milliseconds: 520),
          reverseTransitionDuration: const Duration(milliseconds: 380),
          pageBuilder: (_, _, _) => page,
          transitionsBuilder: (_, animation, _, child) => FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: child,
          ),
        );
      },
    );
  }
}
