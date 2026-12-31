import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:witch_hunt_flutter/confessions.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/main.dart';
import 'package:witch_hunt_flutter/moderator_scripts.dart';
import 'package:witch_hunt_flutter/narrator.dart';
import 'package:witch_hunt_flutter/phase_button.dart';

import 'fakes.dart';

const List<String> names = ['Abigail', 'Giles', 'Tituba', 'Cotton'];

class Table {
  Table(this.tester, this.game);

  final WidgetTester tester;
  final Game game;
  final SilentNarrator narrator = SilentNarrator();

  static Future<Table> open(
    WidgetTester tester, {
    List<String> players = names,
    Game? game,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final table = Table(tester, game ?? Game());
    if (game == null) players.forEach(table.game.addPlayer);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<Narrator>.value(value: table.narrator),
          ChangeNotifierProvider.value(value: table.game),
        ],
        child: const MyApp(),
      ),
    );
    return table;
  }

  List<String> get dead => [
    for (final player in game.players)
      if (player.isOut) player.name,
  ];

  bool get canPressButton =>
      tester.widget<PhaseButton>(find.byType(PhaseButton)).onPressed != null;

  Future<void> openFromMenu(String item) async {
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, item));
    // Not pumpAndSettle, which would also run the countdown.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(String text) async {
    await tester.tap(find.text(text), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> pressButton({int beats = 0}) async {
    await tester.tap(find.byType(PhaseButton));
    await tester.pump();
    for (var i = 0; i < beats; i++) {
      await tester.pump(beat);
    }
  }

  /// Plays a night up to the confessions.
  Future<void> playNight({required String victim, String? saved}) async {
    await openFromMenu('Night Phase');
    await pressButton(beats: 1);
    await tap(victim);
    await pressButton(beats: 1);
    if (saved != null) await tap(saved);
    await pressButton(beats: 2);
  }
}

void main() {
  group('players', () {
    testWidgets('can be added, and a taken name is explained', (tester) async {
      final table = await Table.open(tester, players: []);
      await table.tap('Add Players');
      await tester.pumpAndSettle();

      for (final name in ['Sam', 'Giles', 'sam']) {
        await tester.enterText(find.byType(TextField), name);
        await tester.testTextInput.receiveAction(TextInputAction.send);
        await tester.pumpAndSettle();
      }
      expect(table.game.players.map((p) => p.name), ['Sam', 'Giles']);
      expect(find.textContaining('sam is already playing'), findsOneWidget);
    });

    testWidgets('can be marked dead, brought back and removed', (tester) async {
      final table = await Table.open(tester);
      await table.openFromMenu('Players');

      await tester.tap(find.text('Mark dead').first);
      await tester.pump();
      expect(table.dead, ['Abigail']);
      await table.tap('Bring back');
      expect(table.dead, isEmpty);

      await tester.tap(find.byTooltip('Remove Abigail'));
      await tester.pump();
      expect(table.game.players.map((p) => p.name), [
        'Giles',
        'Tituba',
        'Cotton',
      ]);
    });
  });

  group('dawn', () {
    testWidgets('gives out the Black Cat', (tester) async {
      final table = await Table.open(tester);
      await table.openFromMenu('Black Cat Phase');
      await table.pressButton(beats: 1);
      await table.tap('Tituba');
      await table.pressButton(beats: 1);

      expect(table.narrator.spoken, [...startBlackCat, ...endBlackCat]);
      expect(find.text('Tituba'), findsNothing);
      await table.tap('Reveal Decision');
      expect(find.text('Tituba'), findsOneWidget);
    });

    testWidgets('waits for the opening line and for a choice', (tester) async {
      final table = await Table.open(tester);
      await table.openFromMenu('Black Cat Phase');

      await table.pressButton();
      expect(table.canPressButton, isFalse);
      await table.tap('Tituba');
      expect(table.canPressButton, isFalse, reason: 'too early to choose');

      await tester.pump(beat);
      expect(table.canPressButton, isFalse, reason: 'nobody is chosen');
      await table.tap('Tituba');
      expect(table.canPressButton, isTrue);
      expect(table.narrator.spoken, startBlackCat, reason: 'said once');
    });
  });

  group('night', () {
    testWidgets('runs from the kill to the verdict', (tester) async {
      final table = await Table.open(tester);
      await table.playNight(victim: 'Giles', saved: 'Abigail');

      expect(table.narrator.spoken, [
        ...startNightPhase,
        endNightWitchPhase,
        constableStart,
        constableEnd,
        nightEnd,
      ]);
      expect(find.text('Abigail'), findsOneWidget);
      expect(find.text('Giles'), findsNothing, reason: 'still a secret');

      await table.tap('Everyone confessed already');
      expect(find.text('Giles'), findsOneWidget);
      await table.tap('They are dead!');
      expect(table.dead, ['Giles']);
    });

    testWidgets('needs a victim before it goes on', (tester) async {
      final table = await Table.open(tester);
      await table.openFromMenu('Night Phase');
      await table.pressButton(beats: 1);
      expect(table.canPressButton, isFalse);

      await table.tap('Giles');
      expect(table.canPressButton, isTrue);
      await table.tap('Giles');
      expect(table.canPressButton, isFalse, reason: 'the pick was undone');
    });

    testWidgets('asks for the verdict only once', (tester) async {
      final table = await Table.open(tester);
      await table.playNight(victim: 'Giles', saved: 'Abigail');
      await table.tap('Everyone confessed already');
      await table.tap('They are dead!');
      await tester.pump(const Duration(seconds: Confessions.seconds + 5));

      expect(find.byType(Verdict), findsNothing);
      expect(table.dead, ['Giles']);
    });

    testWidgets('asks once if the time runs out first', (tester) async {
      final table = await Table.open(tester);
      await table.playNight(victim: 'Giles', saved: 'Abigail');
      for (var i = 0; i < Confessions.seconds + 5; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.byType(Verdict), findsOneWidget);
      await table.tap('They are saved!');
      expect(find.byType(Verdict), findsNothing);
      expect(table.dead, isEmpty);
    });

    testWidgets('knows when the Constable saved the victim', (tester) async {
      final table = await Table.open(tester);
      await table.playNight(victim: 'Giles', saved: 'Giles');
      await table.tap('Everyone confessed already');
      expect(find.text('The Constable saved them!'), findsOneWidget);
      expect(find.text('They are dead!'), findsNothing);
      await table.tap('Continue');
      expect(table.dead, isEmpty);
    });

    testWidgets('skips the Constable once the card is out', (tester) async {
      final table = await Table.open(tester);
      await table.openFromMenu('Night Phase');
      await tester.tap(find.byType(Switch));
      await tester.pump();
      await table.pressButton(beats: 1);
      await table.tap('Giles');
      await table.pressButton(beats: 2);

      expect(table.narrator.spoken, [
        ...startNightPhase,
        endNightWitchPhase,
        nightEnd,
      ]);
      expect(find.text('Nobody'), findsOneWidget);
    });

    testWidgets('leaves dead players out of the choices', (tester) async {
      final table = await Table.open(tester);
      table.game.setOut(table.game.players[1], isOut: true);
      await table.openFromMenu('Night Phase');
      await table.pressButton(beats: 1);
      await table.tap('Giles');
      expect(table.canPressButton, isFalse);
    });

    testWidgets('starts afresh for the next night', (tester) async {
      final table = await Table.open(tester);
      await table.playNight(victim: 'Giles', saved: 'Abigail');
      await table.tap('Everyone confessed already');
      await table.tap('They are dead!');

      await table.pressButton(beats: 1);
      expect(table.canPressButton, isFalse, reason: 'no choice is left over');
    });

    testWidgets('survives closing the app before the verdict', (tester) async {
      final store = FakeStore();
      final game = Game(store: store);
      names.forEach(game.addPlayer);
      game.startConfessions(victim: game.players[1], saved: game.players[0]);

      final table = await Table.open(tester, game: await Game.load(store));
      await table.tap('Finish the Night');
      await tester.pump(const Duration(seconds: 1));
      await table.tap('Everyone confessed already');
      expect(find.text('Giles'), findsOneWidget);
    });
  });

  group('leaving a screen', () {
    testWidgets('while a line is being spoken is safe', (tester) async {
      final table = await Table.open(tester);
      await table.openFromMenu('Night Phase');
      await table.pressButton();
      await table.openFromMenu('Rules');
      await tester.pump(beat);
      expect(tester.takeException(), isNull);
    });

    testWidgets('stops its countdown', (tester) async {
      final table = await Table.open(tester);
      await table.playNight(victim: 'Giles', saved: 'Abigail');
      await table.openFromMenu('Players');
      for (var i = 0; i < Confessions.seconds + 5; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.byType(Verdict), findsNothing);
      expect(table.game.attack, isNotNull);
    });
  });

  testWidgets('a new game goes back to the players', (tester) async {
    final table = await Table.open(tester);
    table.game.setOut(table.game.players[0], isOut: true);
    await table.openFromMenu('New Game');
    expect(table.dead, isEmpty);
    expect(find.byIcon(CupertinoIcons.xmark_circle_fill), findsNWidgets(4));
  });

  testWidgets('the rules can be read to the end', (tester) async {
    final table = await Table.open(tester);
    await table.openFromMenu('Rules');
    await tester.scrollUntilVisible(
      find.textContaining('Your rulebook has the final say'),
      300,
    );
    expect(tester.takeException(), isNull);
  });
}
