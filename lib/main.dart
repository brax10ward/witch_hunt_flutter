import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/device/device.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/game/store.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/narration/narrator.dart';
import 'package:witch_hunt_flutter/narration/phone_voice.dart';
import 'package:witch_hunt_flutter/narration/recorded_voice.dart';
import 'package:witch_hunt_flutter/net/net.dart';
import 'package:witch_hunt_flutter/net/tables_service.dart';
import 'package:witch_hunt_flutter/screens/cover_screen.dart';
import 'package:witch_hunt_flutter/screens/join_screen.dart';
import 'package:witch_hunt_flutter/screens/phones_screen.dart';
import 'package:witch_hunt_flutter/screens/players_screen.dart';
import 'package:witch_hunt_flutter/screens/rules_screen.dart';
import 'package:witch_hunt_flutter/screens/table_screen.dart';
import 'package:witch_hunt_flutter/table/host_table.dart';
import 'package:witch_hunt_flutter/table/open_table.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'IM Fell fonts',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  final Store store = Store();
  final Game game = await Game.load(store);

  runApp(
    Tableware(
      store: store,
      game: game,
      // Loading the recordings takes a moment, so it starts right away.
      narrator: Narrator(voices: [RecordedVoice(), PhoneVoice()]),
      device: Device(),
      service: TablesService(net: Net()),
      child: const WitchHunt(),
    ),
  );
}

/// Everything that the pages need, for as long as the app is open.
class Tableware extends StatefulWidget {
  const Tableware({
    super.key,
    required this.store,
    required this.game,
    required this.narrator,
    required this.device,
    required this.service,
    required this.child,
  });

  final Store store;
  final Game game;
  final Narrator narrator;
  final Device device;
  final TablesService service;
  final Widget child;

  @override
  State<Tableware> createState() => _TablewareState();
}

class _TablewareState extends State<Tableware> {
  late final HostTable table = HostTable(
    game: widget.game,
    narrator: widget.narrator,
    device: widget.device,
  );
  late final OpenTable phones = OpenTable(
    table: table,
    service: widget.service,
    store: widget.store,
  );
  late final AppLifecycleListener lifecycle;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onResume: phones.wake);
    phones.restore();
  }

  @override
  void dispose() {
    lifecycle.dispose();
    phones.dispose();
    table.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      Provider.value(value: widget.store),
      Provider.value(value: widget.device),
      Provider.value(value: widget.narrator),
      Provider.value(value: widget.service),
      ChangeNotifierProvider.value(value: widget.game),
      ChangeNotifierProvider.value(value: table),
      ChangeNotifierProvider.value(value: phones),
    ],
    child: widget.child,
  );
}

class WitchHunt extends StatelessWidget {
  const WitchHunt({super.key});

  static Widget _page(String? name) {
    // A link to join a table ends with its code.
    if (name != null && name.startsWith('${JoinScreen.routeName}/')) {
      return JoinScreen(
        code: TablesService.readCode(
          name.substring(JoinScreen.routeName.length),
        ),
      );
    }
    return switch (name) {
      TableScreen.routeName => const TableScreen(),
      PhonesScreen.routeName => const PhonesScreen(),
      PlayersScreen.routeName => const PlayersScreen(),
      RulesScreen.routeName => const RulesScreen(),
      JoinScreen.routeName => const JoinScreen(),
      _ => const CoverScreen(),
    };
  }

  static Route<void> _route(RouteSettings settings) {
    final Widget page = _page(settings.name);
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
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Witch Hunt',
      debugShowCheckedModeBanner: false,
      theme: Salem.day,
      color: Salem.night,
      onGenerateRoute: _route,
      // Puts the pages that lead there underneath, so that going back works.
      onGenerateInitialRoutes: (name) => [
        _route(const RouteSettings(name: CoverScreen.routeName)),
        if (const {
          PhonesScreen.routeName,
          PlayersScreen.routeName,
          RulesScreen.routeName,
        }.contains(name))
          _route(const RouteSettings(name: TableScreen.routeName)),
        if (_page(name) is! CoverScreen) _route(RouteSettings(name: name)),
      ],
    );
  }
}
