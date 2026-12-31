import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/game/player.dart';
import 'package:witch_hunt_flutter/game/store.dart';
import 'package:witch_hunt_flutter/main.dart';
import 'package:witch_hunt_flutter/narration/line.dart';
import 'package:witch_hunt_flutter/narration/pace.dart';
import 'package:witch_hunt_flutter/net/tables_service.dart';
import 'package:witch_hunt_flutter/pages/confessions_page.dart';
import 'package:witch_hunt_flutter/pages/verdict_page.dart';
import 'package:witch_hunt_flutter/screens/join_screen.dart';
import 'package:witch_hunt_flutter/table/guest_table.dart';
import 'package:witch_hunt_flutter/table/host_table.dart';
import 'package:witch_hunt_flutter/table/open_table.dart';
import 'package:witch_hunt_flutter/table/scene.dart';

import 'fakes.dart';

const List<String> names = ['Abigail', 'Giles', 'Tituba', 'Cotton'];
final Uri site = Uri.parse('https://witch.test/');

/// A host and any number of guests, without their screens.
class Around {
  Around(this.tester, {FakeStore? store}) : store = store ?? FakeStore();

  final WidgetTester tester;
  final FakeNet net = FakeNet();
  final FakeStore store;
  final Game game = Game();
  late final TablesService service = TablesService(net: net, site: site);
  late HostTable host = HostTable(
    game: game,
    narrator: SilentNarrator(),
    device: FakeDevice(),
  );
  late OpenTable phones = OpenTable(
    table: host,
    service: service,
    store: store,
  );
  final Map<String, GuestTable> guests = {};
  final Map<String, FakeDevice> devices = {};
  final Map<String, SilentNarrator> narrators = {};

  static Future<Around> sit(
    WidgetTester tester, {
    bool hasDawned = true,
    List<String> withPhones = names,
  }) async {
    final around = Around(tester);
    names.forEach(around.game.addPlayer);
    if (hasDawned) around.game.finishDawn(around.game.players[3]);
    await around.phones.open();
    for (final name in withPhones) {
      await around.join(name);
      around.guests[name]!.sitAs(around.player(name));
    }
    await around.wait();
    addTearDown(around.leave);
    return around;
  }

  Player player(String name) => game.players.firstWhere((p) => p.name == name);

  Future<GuestTable> join(String name) async {
    final guest = GuestTable(
      service: service,
      device: devices[name] = FakeDevice(),
      narrator: narrators[name] = SilentNarrator(),
      code: phones.code!,
      phone: name,
    );
    guests[name]?.dispose();
    guests[name] = guest;
    await wait();
    return guest;
  }

  Future<void> wait([Duration time = const Duration(milliseconds: 200)]) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(time ~/ 4);
    }
  }

  void leave() {
    for (final guest in guests.values) {
      guest.dispose();
    }
    phones.dispose();
    host.dispose();
  }
}

PhaseScene phaseOf(Scene scene) => scene as PhaseScene;

void main() {
  group('joining', () {
    testWidgets('gives each player one phone', (tester) async {
      final around = await Around.sit(tester, withPhones: ['Abigail']);
      expect(around.guests['Abigail']!.me?.name, 'Abigail');
      expect(around.phones.present, {around.player('Abigail').id});

      final other = await around.join('other');
      expect(other.me, isNull);
      expect(around.phones.strangers, 1);
      other.sitAs(around.player('Abigail'));
      await around.wait();
      expect(other.problem, 'seated');
      other.sitAs(around.player('Giles'));
      await around.wait();
      expect(other.me?.name, 'Giles');
      expect(other.problem, isNull);
    });

    testWidgets('adds new names only before the Dawn', (tester) async {
      final around = await Around.sit(tester, hasDawned: false, withPhones: []);
      final guest = await around.join('new');
      guest.sitWithName('abigail');
      await around.wait();
      expect(guest.problem, 'taken');
      guest.sitWithName('Rebecca');
      await around.wait();
      expect(guest.me?.name, 'Rebecca');
      expect(around.game.players, hasLength(5));

      around.game.finishDawn(around.game.players.first);
      final late = await around.join('late');
      late.sitWithName('Samuel');
      await around.wait();
      expect(late.problem, 'started');
      expect(around.game.players, hasLength(5));
    });

    testWidgets('keeps the seat through a lost connection', (tester) async {
      final around = await Around.sit(tester);
      around.net.drop();
      await around.wait();
      expect(around.guests['Giles']!.isLive, isFalse);
      await around.wait(const Duration(seconds: 3));
      expect(around.guests['Giles']!.isLive, isTrue);
      expect(around.guests['Giles']!.me?.name, 'Giles');
      expect(around.phones.present, hasLength(4));
    });

    testWidgets('survives the host being closed and opened', (tester) async {
      final around = await Around.sit(tester);
      final code = around.phones.code;
      around.phones.dispose();
      await around.wait();
      expect(around.guests['Giles']!.isLive, isFalse);

      around.phones = OpenTable(
        table: around.host,
        service: around.service,
        store: around.store,
      );
      await around.phones.restore();
      await around.wait();
      expect(around.phones.code, code);
      expect(around.guests['Giles']!.isLive, isTrue);
      expect(around.guests['Giles']!.me?.name, 'Giles');
    });

    testWidgets('notices a host that vanished', (tester) async {
      final around = await Around.sit(tester);
      final guest = around.guests['Giles']!;
      await around.wait(const Duration(seconds: 60));
      expect(guest.isLive, isTrue, reason: 'nothing happened, but it’s there');

      around.net.isMute = true;
      await around.wait(const Duration(seconds: 28));
      expect(guest.isLive, isFalse);
      around.net.isMute = false;
      await around.wait(const Duration(seconds: 12));
      expect(guest.isLive, isTrue);
    });

    testWidgets('ends when the host closes the table', (tester) async {
      final around = await Around.sit(tester);
      around.phones.close();
      await around.wait();
      expect(around.guests['Giles']!.refusal, 'closed');
      expect(around.phones.code, isNull);
      expect(around.store.saved[Memory.table], isNull);
    });

    testWidgets('a removed player loses their seat', (tester) async {
      final around = await Around.sit(tester);
      around.game.removePlayer(around.player('Giles'));
      await around.wait();
      expect(around.guests['Giles']!.me, isNull);
      expect(around.phones.present, hasLength(3));
    });
  });

  group('a night on every phone', () {
    Future<Around> atWitches(WidgetTester tester) async {
      final around = await Around.sit(tester);
      around.host
        ..open(Phase.night)
        ..start();
      await around.wait(beat);
      await around.wait();
      return around;
    }

    testWidgets('shows the same scene everywhere', (tester) async {
      final around = await atWitches(tester);
      for (final guest in around.guests.values) {
        expect(phaseOf(guest.scene).step, PhaseStep.witches);
        expect(phaseOf(guest.scene).countdown, isNotNull);
      }
      expect(around.devices['Giles']!.isAwake, isTrue);
    });

    testWidgets('is heard on every phone with sound', (tester) async {
      final around = await Around.sit(tester);
      around.guests['Giles']!.setSound(isOn: true);
      expect(around.narrators['Giles']!.isUnlocked, isTrue);
      around.host
        ..open(Phase.night)
        ..start();
      await around.wait(beat);
      await around.wait();
      const lines = [Line.closeEyes, Line.chooseVictim];
      expect((around.host.narrator as SilentNarrator).said, lines);
      expect(around.narrators['Giles']!.said, lines);
      expect(around.narrators['Tituba']!.said, isEmpty);
      expect(around.devices['Giles']!.isWindy, isTrue);
      expect(around.devices['Tituba']!.isWindy, isFalse);

      around.guests['Giles']!.setSound(isOn: false);
      around.guests['Tituba']!.setSound(isOn: true);
      expect(around.devices['Giles']!.isWindy, isFalse);
      expect(around.devices['Tituba']!.isWindy, isTrue);
      around.host.leave();
      await around.wait();
      expect(around.devices['Tituba']!.isWindy, isFalse);
    });

    testWidgets('runs from guests’ taps alone', (tester) async {
      final around = await atWitches(tester);
      around.guests['Abigail']!.pick(around.player('Tituba'));
      await around.wait();
      expect(
        phaseOf(around.guests['Cotton']!.scene).pickedId,
        around.player('Tituba').id,
        reason: 'Witches see each other’s choice',
      );
      around.guests['Cotton']!.pick(around.player('Giles'));
      around.guests['Cotton']!.confirm();
      await around.wait(beat);
      await around.wait();
      expect(phaseOf(around.host.scene).step, PhaseStep.constable);

      around.guests['Tituba']!
        ..pick(around.player('Abigail'))
        ..confirm();
      await around.wait(beat);
      await around.wait();
      final scene = around.guests['Giles']!.scene as ConfessionScene;
      expect(scene.savedId, around.player('Abigail').id);

      around.host.turnCard();
      await around.wait();
      expect((around.guests['Giles']!.scene as VerdictScene).fate, Fate.dead);
      around.host.acceptVerdict();
      await around.wait();
      expect(around.guests['Abigail']!.town.livingCount, 3);
      expect(around.guests['Giles']!.me?.isOut, isTrue);
      expect(around.devices['Giles']!.isAwake, isFalse);
    });

    testWidgets('never tells guests who the victim is', (tester) async {
      final around = await atWitches(tester);
      around.guests['Abigail']!
        ..pick(around.player('Giles'))
        ..confirm();
      await around.wait(const Duration(milliseconds: 100));
      around.net.shown.clear();
      await around.wait(beat);
      around.guests['Tituba']!.confirm();
      await around.wait(beat);
      await around.wait();
      expect(around.host.scene, isA<ConfessionScene>());

      final String giles = '${around.player('Giles').id}';
      expect(around.net.shown, isNotEmpty);
      for (final text in around.net.shown) {
        expect(text, isNot(contains('"picked":$giles')));
        expect(text, isNot(contains('victim')));
      }
    });

    testWidgets('ignores taps that aren’t allowed', (tester) async {
      final around = await atWitches(tester);
      final watcher = await around.join('watcher');
      expect(watcher.canPick(around.player('Giles')), isFalse);
      watcher.confirm();
      around.guests['Abigail']!.confirm();
      await around.wait();
      expect(
        phaseOf(around.host.scene).step,
        PhaseStep.witches,
        reason: 'nobody was chosen',
      );

      around.guests['Abigail']!
        ..pick(around.player('Giles'))
        ..confirm()
        ..confirm();
      await around.wait(beat);
      await around.wait();
      expect(
        phaseOf(around.host.scene).step,
        PhaseStep.constable,
        reason: 'the second tap was for a step that’s over',
      );
      final tituba = around.guests['Tituba']!;
      expect(tituba.canPick(around.player('Tituba')), isFalse);
      expect(tituba.canPick(around.player('Giles')), isTrue);
    });

    testWidgets('leaves the dead out', (tester) async {
      final around = await Around.sit(tester);
      around.game.setOut(around.player('Giles'), isOut: true);
      around.host
        ..open(Phase.night)
        ..start();
      await around.wait(beat);
      await around.wait();
      final dead = around.guests['Giles']!;
      expect(dead.canPick(around.player('Abigail')), isFalse);
      dead.confirm();
      await around.wait();
      expect(phaseOf(around.host.scene).step, PhaseStep.witches);
    });

    testWidgets('lets players confess only for themselves', (tester) async {
      final around = await atWitches(tester);
      around.host
        ..pick(around.player('Giles'))
        ..confirm();
      await around.wait(beat);
      await around.wait();
      around.host.confirm();
      await around.wait(beat);
      await around.wait();

      final abigail = around.guests['Abigail']!;
      abigail.setSpared(around.player('Giles'), isSpared: true);
      await around.wait();
      expect(around.game.attack!.isDeadly, isTrue);
      around.guests['Giles']!.setSpared(around.player('Giles'), isSpared: true);
      await around.wait();
      expect(around.game.attack!.isDeadly, isFalse);
      expect((abigail.scene as ConfessionScene).sparedIds, {
        around.player('Giles').id,
      });
    });
  });

  testWidgets('without internet, one phone still plays', (tester) async {
    final around = Around(tester)..net.isDown = true;
    addTearDown(around.leave);
    names.forEach(around.game.addPlayer);
    await around.phones.open();
    expect(around.phones.hasFailed, isTrue);
    expect(around.phones.code, isNull);
    around.game.finishDawn(around.game.players[0]);
    around.host
      ..open(Phase.night)
      ..start();
    await around.wait(beat);
    around.host
      ..pick(around.player('Giles'))
      ..confirm();
    await around.wait(beat);
    await around.wait();
    expect(phaseOf(around.host.scene).step, PhaseStep.constable);
    around.host.leave();
  });

  test('codes are read however they’re typed', () {
    expect(TablesService.readCode(' bcd fg '), 'BCDFG');
    expect(TablesService.readCode('/BCDFG'), 'BCDFG');
    expect(TablesService.readCode('ABCDE'), isNull);
    expect(TablesService.readCode('BCDF'), isNull);
  });

  group('the screens', () {
    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('a guest can join, choose, confess and see the verdict', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final around = await Around.sit(tester, withPhones: ['Abigail']);

      await tester.pumpWidget(
        Tableware(
          store: FakeStore(),
          game: Game(),
          narrator: SilentNarrator(),
          device: FakeDevice(),
          service: around.service,
          child: const WitchHunt(),
        ),
      );
      await settle(tester);
      await tester.tap(find.text('Join a table'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'nope');
      await tester.tap(find.text('Join'));
      await tester.pump();
      expect(find.textContaining('five letters'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'bcdfg');
      await tester.tap(find.text('Join'));
      await settle(tester);

      expect(find.text('Who Are You?'), findsOneWidget);
      expect(find.text('is here'), findsOneWidget);
      await tester.tap(find.text('Giles'));
      await settle(tester);
      expect(find.text('You are Giles.'), findsOneWidget);
      expect(find.text('Sound on'), findsOneWidget);
      expect(find.text('Let Night Fall'), findsNothing);

      around.host
        ..open(Phase.night)
        ..start();
      await settle(tester);
      await around.wait(beat);
      await tester.tap(find.text('Tituba').last);
      await settle(tester);
      await tester.tap(find.text('Kill Tituba'));
      await settle(tester);
      await around.wait(beat);
      await settle(tester);
      await tester.tap(find.text('Save nobody'));
      await settle(tester);
      await around.wait(beat);
      await settle(tester);

      expect(find.byType(ConfessionsPage), findsOneWidget);
      expect(find.text('Turn Over the Kill Card'), findsNothing);
      await tester.tap(find.text('Giles'));
      await settle(tester);
      expect(around.game.attack!.spared.single.name, 'Giles');

      around.host.turnCard();
      await settle(tester);
      await settle(tester);
      expect(find.byType(VerdictPage), findsOneWidget);
      expect(find.text('Tituba'), findsOneWidget);
      expect(find.text('is dead'), findsOneWidget);
      expect(tester.takeException(), isNull);
      around.host.acceptVerdict();
      await settle(tester);

      await tester.tap(find.text('Leave'));
      await settle(tester);
      expect(find.text('Join a Table'), findsOneWidget);
    });

    testWidgets('the host can open the table', (tester) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final game = Game();
      names.forEach(game.addPlayer);
      final device = FakeDevice();
      await tester.pumpWidget(
        Tableware(
          store: FakeStore(),
          game: game,
          narrator: SilentNarrator(),
          device: device,
          service: TablesService(net: FakeNet(), site: site),
          child: const WitchHunt(),
        ),
      );
      await settle(tester);
      await tester.tap(find.text('Continue the Game'));
      await settle(tester);
      await tester.tap(find.text('Phones'));
      await settle(tester);
      await tester.tap(find.text('Open the Table'));
      await settle(tester);
      expect(find.text('witch.test/BCDFG'), findsOneWidget);
      expect(find.text('Nobody has joined yet.'), findsOneWidget);
      await tester.tap(find.text('Send the link'));
      expect(device.shared, Uri.parse('https://witch.test/BCDFG'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a link goes straight to the table', (tester) async {
      final around = await Around.sit(tester, withPhones: []);
      tester.binding.platformDispatcher.defaultRouteNameTestValue =
          '${JoinScreen.routeName}/BCDFG';
      addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
      );
      await tester.pumpWidget(
        Tableware(
          store: FakeStore(),
          game: Game(),
          narrator: SilentNarrator(),
          device: FakeDevice(),
          service: around.service,
          child: const WitchHunt(),
        ),
      );
      await settle(tester);
      expect(find.text('Who Are You?'), findsOneWidget);
      expect(find.byType(JoinScreen), findsOneWidget);
    });
  });
}
