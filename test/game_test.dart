import 'package:flutter_test/flutter_test.dart';
import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/game/player.dart';
import 'package:witch_hunt_flutter/game/tryal_cards.dart';

import 'fakes.dart';

Game gameWith(List<String> names, {FakeStore? store}) {
  final game = Game(store: store);
  for (final name in names) {
    expect(game.addPlayer(name), isNull);
  }
  return game;
}

List<String> out(Game game) => [
  for (final player in game.players)
    if (player.isOut) player.name,
];

void main() {
  group('names', () {
    test('are trimmed, and empty ones are refused', () {
      final game = gameWith(['  Abigail ']);
      expect(game.players.single.name, 'Abigail');
      expect(game.addPlayer('   '), NameProblem.empty);
      expect(game.players, hasLength(1));
    });

    test('must differ, whatever the capitals', () {
      final game = gameWith(['Sam']);
      expect(game.addPlayer('sam '), NameProblem.taken);
      expect(game.addPlayer('Sam B'), isNull);
      expect(game.players, hasLength(2));
    });

    test('a removed name can be used again by someone new', () {
      final game = gameWith(['Sam', 'Giles']);
      final Player first = game.players.first;
      game.removePlayer(first);
      expect(game.addPlayer('Sam'), isNull);
      expect(game.players.last, isNot(first));
    });
  });

  group('the Black Cat', () {
    test('is with one player at a time', () {
      final game = gameWith(['Abigail', 'Giles']);
      game.giveBlackCat(game.players[0]);
      game.giveBlackCat(game.players[1]);
      expect(game.blackCat?.name, 'Giles');
    });

    test('goes when its owner dies or leaves', () {
      final game = gameWith(['Abigail', 'Giles']);
      game.giveBlackCat(game.players[0]);
      game.setOut(game.players[0], isOut: true);
      expect(game.blackCat, isNull);

      game.giveBlackCat(game.players[1]);
      game.removePlayer(game.players[1]);
      expect(game.blackCat, isNull);
    });
  });

  group('the night', () {
    test('kills the victim', () {
      final game = gameWith(['Abigail', 'Giles', 'Tituba']);
      game.startConfessions(victim: game.players[1], saved: game.players[0]);
      expect(game.attack!.stoppedByConstable, isFalse);
      game.finishNight(isKilled: true);
      expect(out(game), ['Giles']);
      expect(game.attack, isNull);
    });

    test('spares a victim who had the Gavel', () {
      final game = gameWith(['Abigail', 'Giles']);
      game.startConfessions(victim: game.players[1], saved: game.players[1]);
      expect(game.attack!.stoppedByConstable, isTrue);
      game.finishNight(isKilled: false);
      expect(out(game), isEmpty);
    });

    test('spares only a victim who confessed', () {
      final game = gameWith(['Abigail', 'Giles']);
      game.setSpared(game.players[1], isSpared: true);
      game.startConfessions(victim: game.players[1]);
      expect(game.attack!.isDeadly, isTrue, reason: 'too early to confess');

      game.setSpared(game.players[0], isSpared: true);
      expect(game.attack!.isDeadly, isTrue);
      game.setSpared(game.players[1], isSpared: true);
      expect(game.attack!.isDeadly, isFalse);
      game.setSpared(game.players[1], isSpared: false);
      expect(game.attack!.isDeadly, isTrue);
    });

    test('forgets confessions by the next night', () {
      final game = gameWith(['Abigail', 'Giles']);
      game.startConfessions(victim: game.players[1]);
      game.setSpared(game.players[1], isSpared: true);
      game.finishNight(isKilled: false);
      game.startConfessions(victim: game.players[1]);
      expect(game.attack!.isDeadly, isTrue);
    });

    test('nobody saved is not the same as the victim saved', () {
      final game = gameWith(['Abigail', 'Giles']);
      game.startConfessions(victim: game.players[1]);
      expect(game.attack!.saved, isNull);
      expect(game.attack!.stoppedByConstable, isFalse);
    });

    test('a verdict without an attack changes nothing', () {
      final game = gameWith(['Abigail']);
      game.finishNight(isKilled: true);
      expect(out(game), isEmpty);
    });

    test('is dropped if the victim leaves the game', () {
      final game = gameWith(['Abigail', 'Giles']);
      game.startConfessions(victim: game.players[1]);
      game.removePlayer(game.players[1]);
      expect(game.attack, isNull);
    });
  });

  group('the Dawn', () {
    test('is done once the Black Cat is given, and stays done', () {
      final game = gameWith(['Abigail', 'Giles']);
      expect(game.hasDawned, isFalse);
      game.finishDawn(game.players[0]);
      expect(game.blackCat?.name, 'Abigail');

      game.setOut(game.players[0], isOut: true);
      expect(game.blackCat, isNull);
      expect(game.hasDawned, isTrue);
    });

    test('can be run again', () {
      final game = gameWith(['Abigail', 'Giles']);
      game.finishDawn(game.players[0]);
      game.restartDawn();
      expect(game.hasDawned, isFalse);
      expect(game.blackCat, isNull);
    });

    test('is assumed for games saved before it was recorded', () async {
      const saved =
          '{"version":1,"nextId":2,"players":[{"id":1,"name":"A","out":false}],"blackCat":1,"constable":true}';
      expect((await Game.load(FakeStore(saved))).hasDawned, isTrue);
    });
  });

  test('a new game keeps the players and clears everything else', () {
    final game = gameWith(['Abigail', 'Giles', 'Tituba']);
    game.setOut(game.players[2], isOut: true);
    game.giveBlackCat(game.players[0]);
    game.startConfessions(victim: game.players[0], saved: game.players[1]);
    game.hasConstable = false;

    game.reset();
    expect(game.players.map((p) => p.name), ['Abigail', 'Giles', 'Tituba']);
    expect(out(game), isEmpty);
    expect(game.blackCat, isNull);
    expect(game.attack, isNull);
    expect(game.hasConstable, isTrue);
    expect(game.hasDawned, isFalse);
  });

  group('saving', () {
    test('brings everything back', () async {
      final store = FakeStore();
      final game = gameWith(['Abigail', 'Giles', 'Tituba'], store: store);
      game.setOut(game.players[2], isOut: true);
      game.giveBlackCat(game.players[0]);
      game.finishDawn(game.players[0]);
      game.hasConstable = false;
      game.startConfessions(victim: game.players[1], saved: game.players[0]);

      game.setSpared(game.players[1], isSpared: true);
      game.hasWind = false;

      final restored = await Game.load(store);
      expect(restored.toJson(), game.toJson());
      expect(out(restored), ['Tituba']);
      expect(restored.blackCat?.name, 'Abigail');
      expect(restored.attack?.victim.name, 'Giles');
      expect(restored.attack?.saved?.name, 'Abigail');
      expect(restored.hasConstable, isFalse);
      expect(restored.hasDawned, isTrue);
      expect(restored.attack!.isDeadly, isFalse);
      expect(restored.hasWind, isFalse);

      restored.addPlayer('Cotton');
      expect(restored.players.map((p) => p.id).toSet(), hasLength(4));
    });

    for (final (String what, String? saved) in [
      ('nothing saved', null),
      ('text that is not a game', 'nonsense'),
      ('another version', '{"version":99}'),
      (
        'a damaged player',
        '{"version":1,"nextId":3,"players":[{"id":1,"name":"A","out":false},{"id":2}],"blackCat":null,"constable":true}',
      ),
    ]) {
      test('starts a new game with $what', () async {
        final game = await Game.load(FakeStore(saved));
        expect(game.players, isEmpty);
        expect(game.addPlayer('Abigail'), isNull);
      });
    }

    test('the game still works when storage does not', () async {
      final game = await Game.load(BrokenStore());
      expect(game.addPlayer('Abigail'), isNull);
      expect(game.players, hasLength(1));
    });
  });

  test('very long names are cut short', () {
    final game = gameWith(['Bartholomew the Third of Salem Village']);
    expect(
      game.players.single.name.length,
      lessThanOrEqualTo(Game.longestName),
    );
  });

  test('the Tryal cards divide evenly for every number of players', () {
    expect(TryalCards.all.map((c) => c.players), [
      for (var n = 4; n <= 12; n++) n,
    ]);
    for (final cards in TryalCards.all) {
      final total = cards.notWitch + cards.witch + cards.constable;
      expect(total % cards.players, 0, reason: '${cards.players} players');
    }
  });
}
