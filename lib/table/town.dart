import 'package:witch_hunt_flutter/game/game.dart';
import 'package:witch_hunt_flutter/game/player.dart';

/// The town as everyone can see it. It holds no secrets, so it can be shown on
/// any phone.
class Town {
  const Town({
    required this.players,
    this.blackCat,
    this.hasDawned = false,
    this.hasConstable = true,
    this.isNightUnfinished = false,
  });

  Town.of(Game game)
    : players = game.players,
      blackCat = game.blackCat,
      hasDawned = game.hasDawned,
      hasConstable = game.hasConstable,
      isNightUnfinished = game.attack != null;

  final List<Player> players;
  final Player? blackCat;
  final bool hasDawned;
  final bool hasConstable;
  final bool isNightUnfinished;

  int get livingCount => players.where((player) => !player.isOut).length;

  /// Whether anything has happened that a new game would clear.
  bool get hasBegun => hasDawned || livingCount < players.length;

  Player? find(int? id) {
    for (final player in players) {
      if (player.id == id) return player;
    }
    return null;
  }

  Map<String, Object?> toJson() => {
    'players': [
      for (final player in players)
        {'id': player.id, 'name': player.name, 'out': player.isOut},
    ],
    'blackCat': blackCat?.id,
    'dawned': hasDawned,
    'constable': hasConstable,
    'unfinished': isNightUnfinished,
  };

  static Town fromJson(Object? json) {
    if (json case {
      'players': final List<Object?> list,
      'blackCat': final int? blackCat,
      'dawned': final bool dawned,
      'constable': final bool constable,
      'unfinished': final bool unfinished,
    }) {
      final players = [
        for (final item in list)
          if (item case {
            'id': final int id,
            'name': final String name,
            'out': final bool out,
          })
            Player(id: id, name: name, isOut: out),
      ];
      return Town(
        players: List.unmodifiable(players),
        blackCat: players.where((p) => p.id == blackCat).firstOrNull,
        hasDawned: dawned,
        hasConstable: constable,
        isNightUnfinished: unfinished,
      );
    }
    throw FormatException('Unexpected town', json);
  }
}
