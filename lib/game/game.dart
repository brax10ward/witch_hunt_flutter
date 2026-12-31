import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:witch_hunt_flutter/game/attack.dart';
import 'package:witch_hunt_flutter/game/store.dart';
import 'package:witch_hunt_flutter/game/player.dart';

/// Why a name can't be added to the game.
enum NameProblem { empty, taken }

/// The state of the game at the table. Every change is saved, so that closing
/// or refreshing the app doesn't lose it.
class Game extends ChangeNotifier {
  Game({this._store});

  final Store? _store;
  final List<Player> _players = [];
  int _nextId = 1;
  int? _blackCatId;
  bool _hasDawned = false;
  bool _hasConstable = true;
  ({int victim, int? saved})? _attack;
  final Set<int> _spared = {};
  bool _hasWind = true;

  /// Everyone in the game, including players who are out.
  List<Player> get players => List.unmodifiable(_players);

  /// The player with the Black Cat in front of them.
  Player? get blackCat => _find(_blackCatId);

  /// Whether the Dawn has been played. It only happens once a game.
  bool get hasDawned => _hasDawned;

  /// Whether the Constable card is still face-down. Once it's revealed, nobody
  /// acts as the Constable at night.
  bool get hasConstable => _hasConstable;

  set hasConstable(bool value) {
    if (value == _hasConstable) return;
    _hasConstable = value;
    _changed();
  }

  /// Whether wind plays while eyes are closed, to hide the sound of moving.
  /// This is a preference, so a new game doesn't change it.
  bool get hasWind => _hasWind;

  set hasWind(bool value) {
    if (value == _hasWind) return;
    _hasWind = value;
    _changed();
  }

  int get livingCount => _players.where((player) => !player.isOut).length;

  /// The night that's waiting for a verdict, if there is one.
  Attack? get attack {
    final attack = _attack;
    if (attack == null) return null;
    final victim = _find(attack.victim);
    if (victim == null) return null;
    return Attack(
      victim: victim,
      saved: _find(attack.saved),
      spared: {
        for (final player in _players)
          if (_spared.contains(player.id)) player,
      },
    );
  }

  static const int longestName = 24;

  /// Checks a name before it's added. Names must differ, because players pick
  /// each other by name.
  NameProblem? checkName(String name) {
    final wanted = name.trim().toLowerCase();
    if (wanted.isEmpty) return NameProblem.empty;
    if (_players.any((player) => player.name.toLowerCase() == wanted)) {
      return NameProblem.taken;
    }
    return null;
  }

  /// Adds a player, unless [checkName] finds a problem with the name.
  NameProblem? addPlayer(String name) {
    final problem = checkName(name);
    if (problem != null) return problem;
    final trimmed = name.trim();
    _players.add(
      Player(
        id: _nextId++,
        name: trimmed.length > longestName
            ? trimmed.substring(0, longestName).trim()
            : trimmed,
      ),
    );
    _changed();
    return null;
  }

  void removePlayer(Player player) {
    if (!_players.remove(player)) return;
    if (_blackCatId == player.id) _blackCatId = null;
    if (_attack?.victim == player.id) _attack = null;
    _changed();
  }

  /// Marks a player as dead, or brings them back if that was a mistake.
  void setOut(Player player, {required bool isOut}) {
    if (!_markOut(player, isOut: isOut)) return;
    _changed();
  }

  /// Moves the Black Cat to a player, or away from everyone.
  void giveBlackCat(Player? player) {
    if (player != null && !_players.contains(player)) return;
    _blackCatId = player?.id;
    _changed();
  }

  /// Ends the Dawn with the Witches' choice.
  void finishDawn(Player blackCat) {
    _hasDawned = true;
    giveBlackCat(blackCat);
  }

  /// Goes back to before the Dawn, to run it again.
  void restartDawn() {
    _hasDawned = false;
    giveBlackCat(null);
  }

  /// Records what was chosen at night, before anyone confesses.
  void startConfessions({required Player victim, Player? saved}) {
    _attack = (victim: victim.id, saved: saved?.id);
    _spared.clear();
    _changed();
  }

  /// Notes that a player confessed or has Asylum, or takes that back.
  void setSpared(Player player, {required bool isSpared}) {
    if (_attack == null) return;
    final bool isNew = isSpared
        ? _spared.add(player.id)
        : _spared.remove(player.id);
    if (isNew) _changed();
  }

  /// Ends the night. [isKilled] is false if the victim had the Gavel, confessed
  /// or was protected by Asylum.
  void finishNight({required bool isKilled}) {
    final victim = attack?.victim;
    if (victim != null && isKilled) _markOut(victim, isOut: true);
    _attack = null;
    _spared.clear();
    _changed();
  }

  /// Forgets what was chosen, to run the night again.
  void restartNight() {
    if (_attack == null) return;
    _attack = null;
    _spared.clear();
    _changed();
  }

  /// Starts again with the same players.
  void reset() {
    for (var i = 0; i < _players.length; i++) {
      _players[i] = _players[i].copyWith(isOut: false);
    }
    _blackCatId = null;
    _hasDawned = false;
    _hasConstable = true;
    _attack = null;
    _spared.clear();
    _changed();
  }

  bool _markOut(Player player, {required bool isOut}) {
    final index = _players.indexOf(player);
    if (index < 0 || _players[index].isOut == isOut) return false;
    _players[index] = _players[index].copyWith(isOut: isOut);
    // The Black Cat is a blue card, and those are discarded with their owner.
    if (isOut && _blackCatId == player.id) _blackCatId = null;
    return true;
  }

  Player? _find(int? id) {
    for (final player in _players) {
      if (player.id == id) return player;
    }
    return null;
  }

  void _changed() {
    notifyListeners();
    unawaited(_save());
  }

  Future<void> _save() async {
    try {
      await _store?.write(Memory.game, toJson());
    } catch (error) {
      debugPrint('The game could not be saved: $error');
    }
  }

  String toJson() => jsonEncode({
    'version': 1,
    'nextId': _nextId,
    'players': [
      for (final player in _players)
        {'id': player.id, 'name': player.name, 'out': player.isOut},
    ],
    'blackCat': _blackCatId,
    'dawned': _hasDawned,
    'constable': _hasConstable,
    if (_attack case final attack?)
      'attack': {
        'victim': attack.victim,
        'saved': attack.saved,
        'spared': [..._spared],
      },
    'wind': _hasWind,
  });

  /// Opens the saved game. Starts a new one if there isn't one, or if it can't
  /// be read.
  static Future<Game> load(Store store) async {
    final game = Game(store: store);
    try {
      final saved = await store.read(Memory.game);
      if (saved != null) game._restore(jsonDecode(saved));
    } catch (error) {
      debugPrint('The saved game could not be opened: $error');
      return Game(store: store);
    }
    return game;
  }

  void _restore(Object? json) {
    if (json case {
      'version': 1,
      'nextId': final int nextId,
      'players': final List<Object?> players,
      'blackCat': final int? blackCat,
      'constable': final bool constable,
    }) {
      for (final player in players) {
        if (player case {
          'id': final int id,
          'name': final String name,
          'out': final bool out,
        }) {
          _players.add(Player(id: id, name: name, isOut: out));
        } else {
          throw FormatException('Unexpected player', player);
        }
      }
      _nextId = nextId;
      _blackCatId = blackCat;
      _hasConstable = constable;
      // Games saved before this was added have only the Black Cat to go by.
      _hasDawned = json['dawned'] == true || blackCat != null;
      _hasWind = json['wind'] != false;
      if (json case {
        'attack': {'victim': final int victim, 'saved': final int? saved},
      }) {
        _attack = (victim: victim, saved: saved);
        if (json case {'attack': {'spared': final List<Object?> spared}}) {
          _spared.addAll(spared.whereType<int>());
        }
      }
    } else {
      throw const FormatException('Unexpected saved game');
    }
  }
}
