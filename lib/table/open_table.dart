import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:witch_hunt_flutter/game/player.dart';
import 'package:witch_hunt_flutter/game/store.dart';
import 'package:witch_hunt_flutter/narration/line.dart';
import 'package:witch_hunt_flutter/net/connection.dart';
import 'package:witch_hunt_flutter/net/shared_clock.dart';
import 'package:witch_hunt_flutter/net/tables_service.dart';
import 'package:witch_hunt_flutter/table/host_table.dart';
import 'package:witch_hunt_flutter/table/scene.dart';

/// Opens the host's table to other phones. It shows them what the host sees,
/// and carries out what they tap, if they're allowed to.
///
/// The game doesn't need this. Without it, or without internet, it's played on
/// the host's phone alone.
class OpenTable extends ChangeNotifier {
  OpenTable({required this.table, required this.service, required this.store}) {
    table.addListener(_tableChanged);
    table.narrator
      ..onLine = _announce
      ..onHush = _hush;
  }

  final HostTable table;
  final TablesService service;
  final Store store;

  Connection? _connection;
  String? _code;
  String? _key;

  /// Which player each phone belongs to. Phones keep their seat when they lose
  /// their connection.
  final Map<String, int> _seats = {};
  Set<String> _online = {};
  Timer? _showSoon;
  Timer? _pulse;

  /// How often guests hear that this phone is still here. A phone that dies
  /// or loses its signal can't say goodbye.
  static const Duration pulse = Duration(seconds: 10);

  /// What to type on another phone, once the table is open.
  String? get code => _code;
  bool isOpening = false;
  bool hasFailed = false;
  bool get isConnected => _connection?.isConnected ?? false;

  /// The players whose phone is here now.
  Set<int> get present => {for (final phone in _online) ?_seats[phone]};

  /// The phones that haven't said whose they are yet.
  int get strangers =>
      _online.where((phone) => !_seats.containsKey(phone)).length;

  @override
  void dispose() {
    table.removeListener(_tableChanged);
    table.narrator
      ..onLine = null
      ..onHush = null;
    _showSoon?.cancel();
    _pulse?.cancel();
    _connection?.close();
    super.dispose();
  }

  /// Opens the table again after the app was closed or refreshed.
  Future<void> restore() async {
    try {
      final saved = await store.read(Memory.table);
      if (saved == null) return;
      if (jsonDecode(saved) case {
        'code': final String code,
        'key': final String key,
        'seats': final Map<String, Object?> seats,
      }) {
        for (final MapEntry(key: phone, value: player) in seats.entries) {
          if (player is int) _seats[phone] = player;
        }
        _connect(code, key);
      }
    } catch (error) {
      debugPrint('OpenTable: could not go back to the table: $error');
    }
  }

  Future<void> open() async {
    if (isOpening || _code != null) return;
    isOpening = true;
    hasFailed = false;
    notifyListeners();
    try {
      final (:code, :key) = await service.open();
      _connect(code, key);
      _save();
    } catch (error) {
      debugPrint('OpenTable: could not open: $error');
      hasFailed = true;
    }
    isOpening = false;
    notifyListeners();
  }

  /// Sends the other phones home.
  void close() {
    _connection?.send({'t': 'close'});
    _forget();
  }

  void wake() => _connection?.wake();

  void _connect(String code, String key) {
    _code = code;
    _key = key;
    _pulse?.cancel();
    _pulse = Timer.periodic(pulse, (_) {
      if (_online.isNotEmpty) _tellAll({'here': true, ..._stamp});
    });
    _connection = Connection(
      net: service.net,
      address: service.hostAddress(code, key),
      onMessage: _received,
      onChange: ({required isConnected}) {
        if (isConnected) {
          _show();
        } else {
          _online = {};
        }
        notifyListeners();
      },
      onRefused: (reason) {
        debugPrint('OpenTable: the table is gone: $reason');
        _forget();
      },
    );
    notifyListeners();
  }

  void _forget() {
    _pulse?.cancel();
    _connection?.close();
    _connection = null;
    _code = _key = null;
    _seats.clear();
    _online = {};
    _save();
    notifyListeners();
  }

  void _save() {
    final text = _code == null
        ? null
        : jsonEncode({'code': _code, 'key': _key, 'seats': _seats});
    store
        .write(Memory.table, text)
        .catchError((Object e) => debugPrint('OpenTable: not saved: $e'));
  }

  void _tableChanged() {
    if (_code == null) return;
    // A seat goes when its player does.
    final players = {for (final player in table.town.players) player.id};
    final before = _seats.length;
    _seats.removeWhere((phone, player) {
      if (players.contains(player)) return false;
      _tellSeat(phone, null);
      return true;
    });
    if (_seats.length != before) {
      _save();
      notifyListeners();
    }
    // Several changes in a row are shown as one.
    _showSoon ??= Timer(const Duration(milliseconds: 50), _show);
  }

  void _show() {
    _showSoon?.cancel();
    _showSoon = null;
    _connection?.send({
      't': 'show',
      'town': table.town.toJson(),
      'scene': table.scene.toJson(),
      'taken': [...present],
      'wind': table.isWindy,
      ..._stamp,
    });
  }

  /// How early a line is announced, so that even a slow phone is ready.
  static const Duration _notice = Duration(milliseconds: 700);

  /// Lets every phone say a line together. Returns how long to wait with it.
  Duration _announce(Line line) {
    final connection = _connection;
    if (_online.isEmpty || connection == null || !connection.isConnected) {
      return Duration.zero;
    }
    _tellAll({
      'say': line.name,
      'at': SharedClock.now() + _notice.inMilliseconds,
      ..._stamp,
    });
    return _notice;
  }

  /// Lets guests compare clocks.
  Map<String, Object?> get _stamp => {
    'sent': SharedClock.now(),
    'delay': _connection?.delay.inMilliseconds ?? 0,
  };

  void _hush() {
    if (_online.isNotEmpty) _tellAll({'hush': true});
  }

  void _tellAll(Map<String, Object?> message) =>
      _connection?.send({'t': 'all', 'm': message});

  void _tell(String phone, Map<String, Object?> message) =>
      _connection?.send({'t': 'tell', 'to': phone, 'm': message});

  void _tellSeat(String phone, int? player) => _tell(phone, {'seat': player});

  void _received(Map<String, Object?> message) {
    switch (message) {
      case {'t': 'guests', 'ids': final List<Object?> ids}:
        final online = {...ids.whereType<String>()};
        for (final phone in online.difference(_online)) {
          _tellSeat(phone, _seats[phone]);
        }
        _online = online;
        _show();
        notifyListeners();
      case {
        't': 'do',
        'from': final String phone,
        'a': final Map<String, Object?> action,
      }:
        _do(phone, action);
    }
  }

  void _do(String phone, Map<String, Object?> action) {
    switch (action) {
      case {'do': 'sit', 'player': final int id}:
        _sit(phone, table.town.find(id));
      case {'do': 'sit', 'name': final String name}:
        if (table.town.hasDawned) {
          _tell(phone, {'problem': 'started'});
          return;
        }
        final problem = table.game.addPlayer(name);
        if (problem == null) {
          _sit(phone, table.town.players.last);
        } else {
          _tell(phone, {'problem': problem.name});
        }
      case {'do': 'stand'}:
        _seats.remove(phone);
        _tellSeat(phone, null);
        _seatsChanged();
      default:
        final Player? player = table.town.find(_seats[phone]);
        if (player != null) _play(player, action);
    }
  }

  void _sit(String phone, Player? player) {
    if (player == null) return;
    final bool isTaken = _seats.entries.any(
      (seat) =>
          seat.value == player.id &&
          seat.key != phone &&
          _online.contains(seat.key),
    );
    if (isTaken) {
      _tell(phone, {'problem': 'seated'});
      return;
    }
    _seats
      ..removeWhere((_, id) => id == player.id)
      ..[phone] = player.id;
    _tellSeat(phone, player.id);
    _seatsChanged();
  }

  void _seatsChanged() {
    _save();
    _show();
    notifyListeners();
  }

  /// Carries out what a player tapped on their own phone.
  void _play(Player me, Map<String, Object?> action) {
    final scene = table.scene;
    switch (action) {
      case {'do': 'spare', 'on': final bool on} when !me.isOut:
        table.setSpared(me, isSpared: on);
      case {
            'do': 'pick' || 'confirm',
            'step': final String step,
            'picked': final int? id,
          }
          when scene is PhaseScene && scene.step.name == step && !me.isOut:
        // The Constable can't choose themselves.
        if (scene.step == PhaseStep.constable && id == me.id) return;
        table.pick(table.town.find(id));
        if (action['do'] == 'confirm') table.confirm();
    }
  }
}
