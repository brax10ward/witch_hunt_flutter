import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/look/fuse.dart';
import 'package:witch_hunt_flutter/look/printed_button.dart';
import 'package:witch_hunt_flutter/look/salem.dart';
import 'package:witch_hunt_flutter/main.dart';
import 'package:witch_hunt_flutter/narration/line.dart';
import 'package:witch_hunt_flutter/narration/pace.dart';
import 'package:witch_hunt_flutter/net/tables_service.dart';
import 'package:witch_hunt_flutter/pages/confessions_page.dart';
import 'package:witch_hunt_flutter/pages/town_page.dart';
import 'package:witch_hunt_flutter/pages/verdict_page.dart';
import 'package:witch_hunt_flutter/table/host_table.dart';

import 'fakes.dart';

const List<String> four = ['Abigail', 'Giles', 'Tituba', 'Cotton'];
const List<String> twelve = [
  ...four,
  'Rebecca',
  'Samuel',
  'Martha',
  'Mary Warren',
  'John',
  'Ann',
  'Bartholomew the Elder',
  'Sarah',
];

class Table {
  Table(this.tester, this.game);

  final WidgetTester tester;
  final Game game;
  final SilentNarrator narrator = SilentNarrator();
  final FakeDevice device = FakeDevice();

  static Future<Table> open(
    WidgetTester tester, {
    List<String> players = four,
    bool hasDawned = false,
    Game? game,
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final table = Table(tester, game ?? Game());
    if (game == null) {
      players.forEach(table.game.addPlayer);
      if (hasDawned) table.game.finishDawn(table.game.players.first);
    }
    await tester.pumpWidget(
      Tableware(
        store: FakeStore(),
        game: table.game,
        narrator: table.narrator,
        device: table.device,
        service: TablesService(
          net: FakeNet(),
          site: Uri.parse('https://witch.test/'),
        ),
        child: const WitchHunt(),
      ),
    );
    await table.wait();
    return table;
  }

  List<String> get dead => [
    for (final player in game.players)
      if (player.isOut) player.name,
  ];

  /// Whether the main button at the bottom of the page can be pressed.
  bool get canGoOn =>
      tester.widget<PrintedButton>(find.byType(PrintedButton).last).onPressed !=
      null;

  /// Lets the page settle. pumpAndSettle can't, because the candle never does.
  Future<void> wait([Duration time = const Duration(seconds: 1)]) async {
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await tester.pump(time ~/ 10);
    }
  }

  Future<void> tap(String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pump();
    await tester.tap(find.text(text).last, warnIfMissed: false);
    await wait();
  }

  Future<void> beats(int count) => wait(beat * count);

  /// Ends the confessions and waits for the Kill card to turn over.
  Future<void> turnCard() async {
    await tap('Turn Over the Kill Card');
    await wait(const Duration(seconds: 2));
  }

  /// Plays a night from the town up to the confessions.
  Future<void> playNight({required String victim, String? saved}) async {
    await tap('Let Night Fall');
    await tap('Begin');
    await beats(1);
    await tap(victim);
    await tap('Kill $victim');
    await beats(1);
    if (game.hasConstable) {
      if (saved != null) await tap(saved);
      await tap(saved == null ? 'Save nobody' : 'Save $saved');
      await beats(1);
    }
  }
}

void main() {
  testWidgets('a whole game can be set up from the cover', (tester) async {
    final table = await Table.open(tester, players: []);
    await table.tap('Gather the Town');
    for (final name in ['Sam', 'Giles', 'sam']) {
      await tester.enterText(find.byType(TextField), name);
      await table.tap('Add');
    }
    expect(find.textContaining('sam is already playing'), findsOneWidget);
    for (final name in ['Tituba', 'Cotton']) {
      await tester.enterText(find.byType(TextField), name);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await table.wait();
    }
    expect(table.game.players.map((p) => p.name), [
      'Sam',
      'Giles',
      'Tituba',
      'Cotton',
    ]);

    await table.tap('Back to town');
    expect(find.text('All four are living.'), findsOneWidget);
    expect(find.text('Deal five Tryal cards to each player'), findsOneWidget);
    expect(find.text('18 Not a Witch, 1 Witch, 1 Constable'), findsOneWidget);
    expect(find.text('Begin the Dawn'), findsOneWidget);
  });

  testWidgets('the status bar matches each page', (tester) async {
    final table = await Table.open(tester, hasDawned: true);
    Color? colour() => SystemChrome.latestStyle?.statusBarColor;
    expect(colour(), Salem.night);
    await table.tap('Continue the Game');
    expect(colour(), Salem.parchmentEdge);
    await table.tap('Let Night Fall');
    expect(colour(), Salem.night);
  });

  group('the town', () {
    testWidgets('keeps track of the dead and the Black Cat', (tester) async {
      final table = await Table.open(tester, hasDawned: true);
      await table.tap('Continue the Game');

      await table.tap('Giles');
      await table.tap('Give the Black Cat');
      expect(table.game.blackCat?.name, 'Giles');

      await table.tap('Giles');
      await table.tap('Mark as dead');
      expect(table.dead, ['Giles']);
      expect(table.game.blackCat, isNull);
      expect(find.text('Three living, one dead.'), findsOneWidget);

      await table.tap('Giles');
      await table.tap('Bring back to life');
      expect(table.dead, isEmpty);
    });

    testWidgets('says when there are too few to play', (tester) async {
      final table = await Table.open(tester, players: ['Abigail', 'Giles']);
      await table.tap('Continue the Game');
      expect(
        find.text('The game is for four to twelve players.'),
        findsOneWidget,
      );
    });
  });

  group('dawn', () {
    testWidgets('gives out the Black Cat', (tester) async {
      final table = await Table.open(tester);
      await table.tap('Continue the Game');
      await table.tap('Begin the Dawn');
      await table.tap('Begin');
      await table.beats(1);
      expect(table.canGoOn, isFalse, reason: 'nobody is chosen');

      await table.tap('Tituba');
      await table.tap('Give to Tituba');
      await table.beats(1);
      expect(table.narrator.said, [
        Line.closeEyes,
        Line.giveBlackCat,
        Line.witchesClose,
        Line.openEyes,
      ]);
      expect(find.text('has the Black Cat, and goes first.'), findsOneWidget);

      await table.tap('To the Town');
      expect(table.game.blackCat?.name, 'Tituba');
      expect(find.text('Let Night Fall'), findsOneWidget);
    });
  });

  group('night', () {
    Future<Table> openTown(WidgetTester tester) async {
      final table = await Table.open(tester, hasDawned: true);
      await table.tap('Continue the Game');
      return table;
    }

    testWidgets('runs from the kill to the town', (tester) async {
      final table = await openTown(tester);
      await table.playNight(victim: 'Giles', saved: 'Abigail');
      expect(table.narrator.said, [
        Line.closeEyes,
        Line.chooseVictim,
        Line.witchesClose,
        Line.constableOpen,
        Line.constableClose,
        Line.confess,
      ]);
      expect(find.byType(VerdictPage), findsNothing, reason: 'still a secret');

      await table.turnCard();
      expect(find.text('is dead'), findsOneWidget);
      await table.tap('Back to Town');
      expect(table.dead, ['Giles']);
      expect(find.byType(TownPage), findsOneWidget);
      expect(find.text('Three living, one dead.'), findsOneWidget);
    });

    testWidgets('spares a victim who confessed', (tester) async {
      final table = await openTown(tester);
      await table.playNight(victim: 'Giles', saved: 'Abigail');
      await table.tap('Tituba');
      await table.tap('Giles');
      await table.turnCard();
      expect(find.text('They confessed, or have Asylum.'), findsOneWidget);
      await table.tap('Back to Town');
      expect(table.dead, isEmpty);
    });

    testWidgets('kills a victim whose confession was taken back', (
      tester,
    ) async {
      final table = await openTown(tester);
      await table.playNight(victim: 'Giles', saved: 'Abigail');
      await table.tap('Giles');
      await table.tap('Giles');
      await table.turnCard();
      await table.tap('Back to Town');
      expect(table.dead, ['Giles']);
    });

    testWidgets('spares a victim who has the Gavel', (tester) async {
      final table = await openTown(tester);
      await table.playNight(victim: 'Giles', saved: 'Giles');
      await table.turnCard();
      expect(find.text('The Constable’s Gavel saved them.'), findsOneWidget);
      await table.tap('Back to Town');
      expect(table.dead, isEmpty);
    });

    testWidgets('lets the table correct the verdict', (tester) async {
      final table = await openTown(tester);
      await table.playNight(victim: 'Giles', saved: 'Abigail');
      await table.turnCard();
      await table.tap('No, they live');
      expect(find.text('lives'), findsOneWidget);
      await table.tap('Back to Town');
      expect(table.dead, isEmpty);
    });

    testWidgets('gives the verdict only once', (tester) async {
      final table = await openTown(tester);
      await table.playNight(victim: 'Giles', saved: 'Abigail');
      await table.turnCard();
      await table.tap('Back to Town');
      await table.wait(HostTable.confessionTime * 2);
      expect(find.byType(VerdictPage), findsNothing);
      expect(table.dead, ['Giles']);
    });

    testWidgets('gives the verdict when the sand runs out', (tester) async {
      final table = await openTown(tester);
      await table.playNight(victim: 'Giles', saved: 'Abigail');
      await table.wait(HostTable.confessionTime * 2);
      expect(find.byType(VerdictPage), findsOneWidget);
      await table.tap('Back to Town');
      expect(find.byType(TownPage), findsOneWidget);
    });

    testWidgets('needs a victim, and a choice can be undone', (tester) async {
      final table = await openTown(tester);
      await table.tap('Let Night Fall');
      await table.tap('Begin');
      await table.beats(1);
      expect(table.canGoOn, isFalse);
      await table.tap('Giles');
      expect(table.canGoOn, isTrue);
      await table.tap('Giles');
      expect(table.canGoOn, isFalse);
    });

    testWidgets('goes on by itself when time runs out', (tester) async {
      final table = await openTown(tester);
      await table.tap('Let Night Fall');
      await table.tap('Begin');
      await table.beats(1);
      await table.wait(const Duration(seconds: 40));
      expect(
        find.text('Who dies tonight?'),
        findsOneWidget,
        reason: 'waits for a victim, however long it takes',
      );

      await table.tap('Giles');
      await table.tap('Kill Giles');
      await table.beats(1);
      expect(find.byType(Fuse), findsOneWidget);
      await table.wait(const Duration(seconds: 20));
      await table.beats(2);
      expect(find.byType(ConfessionsPage), findsOneWidget);
      expect(table.game.attack?.saved, isNull);
    });

    testWidgets('uses the choice made when time runs out', (tester) async {
      final table = await openTown(tester);
      await table.tap('Let Night Fall');
      await table.tap('Begin');
      await table.beats(1);
      await table.tap('Giles');
      await table.wait(const Duration(seconds: 32));
      await table.beats(1);
      expect(table.narrator.said, contains(Line.constableOpen));
    });

    testWidgets('skips the Constable once the card is out', (tester) async {
      final table = await openTown(tester);
      await tester.tap(find.byType(Switch));
      await table.playNight(victim: 'Giles');
      expect(table.narrator.said, [
        Line.closeEyes,
        Line.chooseVictim,
        Line.witchesClose,
        Line.confess,
      ]);
    });

    testWidgets('leaves dead players out of the choices', (tester) async {
      final table = await openTown(tester);
      table.game.setOut(table.game.players[1], isOut: true);
      await table.wait();
      await table.tap('Let Night Fall');
      await table.tap('Begin');
      await table.beats(1);
      await table.tap('Giles');
      expect(table.canGoOn, isFalse);
    });

    testWidgets('survives closing the app before the verdict', (tester) async {
      final store = FakeStore();
      final game = Game(store: store);
      four.forEach(game.addPlayer);
      game.finishDawn(game.players[2]);
      game.startConfessions(victim: game.players[1], saved: game.players[0]);
      game.setSpared(game.players[1], isSpared: true);

      final table = await Table.open(tester, game: await Game.load(store));
      await table.tap('Finish the Night');
      await table.turnCard();
      expect(find.text('They confessed, or have Asylum.'), findsOneWidget);
    });

    testWidgets('plays wind only while eyes are closed', (tester) async {
      final table = await openTown(tester);
      expect(table.device.isAwake, isFalse);
      await table.tap('Let Night Fall');
      expect(table.device.isAwake, isTrue);
      expect(table.device.isWindy, isFalse);
      await table.tap('Begin');
      expect(table.device.isWindy, isTrue);
      await table.beats(1);
      await table.tap('Giles');
      await table.tap('Kill Giles');
      await table.beats(1);
      await table.tap('Save nobody');
      expect(table.device.isWindy, isTrue);
      await table.beats(1);
      expect(find.byType(ConfessionsPage), findsOneWidget);
      expect(table.device.isWindy, isFalse);
      expect(table.device.isAwake, isTrue);
      await table.turnCard();
      await table.tap('Back to Town');
      expect(table.device.isAwake, isFalse);
    });

    testWidgets('is quiet when the wind is turned off', (tester) async {
      final table = await openTown(tester);
      await table.tap('Let Night Fall');
      await tester.tap(find.byType(Switch));
      await table.wait();
      await table.tap('Begin');
      expect(table.device.gusts, 0);
      expect(table.game.hasWind, isFalse);
      await table.beats(1);
    });

    testWidgets('can be left while a line is being said', (tester) async {
      final table = await openTown(tester);
      await table.tap('Let Night Fall');
      await tester.tap(find.text('Begin'));
      await tester.pump();
      await tester.binding.handlePopRoute();
      await table.beats(3);
      expect(find.byType(TownPage), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(table.game.attack, isNull);
      expect(table.device.isWindy, isFalse);
      expect(table.device.isAwake, isFalse);
    });
  });

  testWidgets('a new game is only started after asking', (tester) async {
    final table = await Table.open(tester, hasDawned: true);
    table.game.setOut(table.game.players[1], isOut: true);
    await table.tap('Start a new game');
    await table.tap('Keep playing');
    expect(table.dead, ['Giles']);

    await table.tap('Start a new game');
    await table.tap('New game');
    expect(table.dead, isEmpty);
    expect(find.text('Begin the Dawn'), findsOneWidget);
  });

  testWidgets('a new game can be started from the town', (tester) async {
    final table = await Table.open(tester, hasDawned: true);
    await table.tap('Continue the Game');
    table.game.setOut(table.game.players[1], isOut: true);
    await table.wait();

    await table.tap('New game');
    await table.tap('Keep playing');
    expect(table.dead, ['Giles']);

    await table.tap('New game');
    // The button in the question, not the one in the toolbar.
    await table.tap('New game');
    expect(table.dead, isEmpty);
    expect(table.game.players, hasLength(4));
    expect(find.text('Begin the Dawn'), findsOneWidget);
    // There's nothing to start over yet.
    expect(find.text('New game'), findsNothing);
  });

  for (final int count in const [4, 7, 12]) {
    testWidgets('a whole game works with $count players', (tester) async {
      final table = await Table.open(tester, players: [...twelve.take(count)]);
      await table.tap('Continue the Game');
      await table.tap('Begin the Dawn');
      await table.tap('Begin');
      await table.beats(1);
      await table.tap(twelve[1]);
      await table.tap('Give to ${twelve[1]}');
      await table.beats(1);
      await table.tap('To the Town');

      // Every night someone dies, until two are left. The Constable is revealed
      // after the first night, and someone confesses on the second.
      final expected = <String>[];
      for (var night = 1; table.game.livingCount > 2; night++) {
        final living = [
          for (final player in table.game.players)
            if (!player.isOut) player.name,
        ];
        await table.playNight(
          victim: living.last,
          saved: night == 1 ? living.first : null,
        );
        final bool confesses = night == 2;
        if (confesses) await table.tap(living.last);
        await table.turnCard();
        await table.tap('Back to Town');
        if (!confesses) expected.insert(0, living.last);
        if (night == 1) {
          await tester.tap(find.byType(Switch));
          await table.wait();
        }
        expect(table.dead, expected, reason: 'night $night');
      }
      expect(table.dead, hasLength(count - 2));
      expect(tester.takeException(), isNull);
    });
  }

  // Overflowing text fails a test, so these also check that everything fits.
  for (final (String device, Size size, List<String> players) in [
    ('a small phone', const Size(320, 568), twelve),
    ('an iPhone SE', const Size(375, 667), twelve),
    ('a large phone', const Size(430, 932), four),
    ('an iPad', const Size(820, 1180), twelve),
    ('a phone on its side', const Size(844, 390), twelve),
  ]) {
    testWidgets('a night fits on $device', (tester) async {
      final table = await Table.open(
        tester,
        players: players,
        hasDawned: true,
        size: size,
      );
      await table.tap('Continue the Game');
      await table.playNight(victim: 'Giles', saved: 'Abigail');
      await table.tap('Tituba');
      await table.turnCard();
      await table.tap('Back to Town');
      expect(tester.takeException(), isNull);
      expect(table.dead, ['Giles']);
    });
  }

  testWidgets('the rules can be read to the end', (tester) async {
    final table = await Table.open(tester);
    await table.tap('Continue the Game');
    await table.tap('Rules');
    await tester.scrollUntilVisible(
      find.textContaining('Your rulebook has the final say'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(tester.takeException(), isNull);
  });
}
