import 'dart:async';

import 'package:witch_hunt_flutter/device/device.dart';
import 'package:witch_hunt_flutter/game/player.dart';
import 'package:witch_hunt_flutter/narration/line.dart';
import 'package:witch_hunt_flutter/narration/narrator.dart';
import 'package:witch_hunt_flutter/net/connection.dart';
import 'package:witch_hunt_flutter/net/shared_clock.dart';
import 'package:witch_hunt_flutter/net/tables_service.dart';
import 'package:witch_hunt_flutter/table/game_table.dart';
import 'package:witch_hunt_flutter/table/open_table.dart';
import 'package:witch_hunt_flutter/table/scene.dart';
import 'package:witch_hunt_flutter/table/town.dart';

/// A table on another phone. It shows what the host shows, and sends taps back.
class GuestTable extends GameTable {
  GuestTable({
    required TablesService service,
    required this.device,
    required this.narrator,
    required this.code,
    required String phone,
  }) {
    _connection = Connection(
      net: service.net,
      address: service.guestAddress(code, phone),
      onMessage: _received,
      onChange: ({required isConnected}) {
        _isFresh = false;
        notifyListeners();
      },
      onRefused: (reason) {
        refusal = reason;
        _silence?.cancel();
        _isWindy = false;
        _blow();
        device.letSleep();
        notifyListeners();
      },
    );
  }

  final Device device;
  final Narrator narrator;
  final String code;
  late final Connection _connection;

  Town? _town;
  Scene _scene = const TownScene();
  int? _seat;

  /// Why this phone isn't at the table any more.
  String? refusal;

  /// Why the last attempt to sit down failed.
  String? problem;

  /// The players whose phone is already here.
  Set<int> taken = const {};

  bool _hasHost = true;

  /// Runs out when the host hasn't been heard for a while.
  Timer? _silence;
  bool _isWindy = false;
  bool _hasSound = false;
  final SharedClock _clock = SharedClock();

  /// The first scene after connecting may have been kept for a while, so it
  /// says nothing about the time.
  bool _isFresh = false;

  /// Whether this phone plays the narrator and the wind too. It starts off,
  /// because browsers only allow sound after a tap.
  bool get hasSound => _hasSound;

  /// Call this from a tap.
  void setSound({required bool isOn}) {
    if (isOn) {
      narrator.unlock();
      device.unlock();
    }
    if (isOn == _hasSound) return;
    _hasSound = isOn;
    if (!isOn) narrator.hush();
    _blow();
    notifyListeners();
  }

  bool _isBlowing = false;

  void _blow() {
    final bool shouldBlow = _isWindy && _hasSound;
    if (shouldBlow == _isBlowing) return;
    _isBlowing = shouldBlow;
    shouldBlow ? device.startWind() : device.stopWind();
  }

  /// Whether the host's phone is here. Nothing happens without it.
  bool get isLive => _connection.isConnected && _hasHost;

  bool get hasTown => _town != null;

  @override
  Town get town => _town ?? const Town(players: []);

  @override
  Scene get scene => _scene;

  @override
  Player? get me => town.find(_seat);

  @override
  void dispose() {
    _silence?.cancel();
    _connection.close();
    narrator.hush();
    device.stopWind();
    device.letSleep();
    super.dispose();
  }

  void wake() => _connection.wake();

  void _received(Map<String, Object?> message) {
    final bool isFromHost = message['t'] != 'host';
    if (isFromHost || message['on'] == true) {
      _silence?.cancel();
      _silence = Timer(OpenTable.pulse * 2.5, () {
        _hasHost = false;
        notifyListeners();
      });
    }
    // A scene that was kept doesn't mean the host is here now.
    if (isFromHost && !_hasHost && message['t'] == 'told') {
      _hasHost = true;
      notifyListeners();
    }
    switch (message) {
      case {
        't': 'show',
        'town': final Object town,
        'scene': final Object scene,
        'taken': final List<Object?> taken,
      }:
        _town = Town.fromJson(town);
        this.taken = {...taken.whereType<int>()};
        _compareClocks(message);
        _setScene(Scene.fromJson(scene));
        _isWindy = message['wind'] == true;
        _blow();
      case {'t': 'host', 'on': final bool on}:
        _hasHost = on;
      case {
        't': 'told',
        'm':
            {'say': final String name, 'at': final int time} && final Map stamp,
      }:
        _compareClocks(stamp);
        final line = Line.values.asNameMap()[name];
        if (line != null && _hasSound) {
          narrator.say(line, after: _clock.until(time));
        }
        return;
      case {'t': 'told', 'm': {'here': true} && final Map stamp}:
        _compareClocks(stamp);
        return;
      case {'t': 'told', 'm': {'hush': true}}:
        narrator.hush();
        return;
      case {'t': 'told', 'm': {'seat': final int? seat}}:
        _seat = seat;
        problem = null;
      case {'t': 'told', 'm': {'problem': final String reason}}:
        problem = reason;
      default:
        return;
    }
    notifyListeners();
  }

  void _compareClocks(Map<Object?, Object?> stamp) {
    if (stamp case {'sent': final int sent, 'delay': final int delay}
        when _isFresh) {
      _clock.heard(
        sent: sent,
        transit: Duration(milliseconds: delay) + _connection.delay,
      );
    }
    _isFresh = true;
  }

  void _setScene(Scene scene) {
    if (scene is TownScene && _scene is! TownScene) device.letSleep();
    if (scene is! TownScene && _scene is TownScene) device.keepAwake();
    _scene = scene;
  }

  void _send(Map<String, Object?> action) =>
      _connection.send({'t': 'do', 'a': action});

  void sitAs(Player player) => _send({'do': 'sit', 'player': player.id});

  void sitWithName(String name) => _send({'do': 'sit', 'name': name});

  void stand() => _send({'do': 'stand'});

  void clearProblem() {
    if (problem == null) return;
    problem = null;
    notifyListeners();
  }

  @override
  bool canPick(Player player) {
    final scene = _scene;
    final me = this.me;
    return scene is PhaseScene &&
        scene.step.isChoosing &&
        me != null &&
        !me.isOut &&
        !player.isOut &&
        // The Constable can't choose themselves.
        !(scene.step == PhaseStep.constable && player == me);
  }

  @override
  void pick(Player? player) {
    final scene = _scene;
    if (scene is! PhaseScene || (player != null && !canPick(player))) return;
    // Shown here at once, without waiting for the host to answer.
    _scene = PhaseScene(
      phase: scene.phase,
      step: scene.step,
      pickedId: player?.id,
      countdown: scene.countdown,
    );
    notifyListeners();
    _send({'do': 'pick', 'step': scene.step.name, 'picked': player?.id});
  }

  @override
  void confirm() {
    final scene = _scene;
    if (scene is! PhaseScene) return;
    _send({'do': 'confirm', 'step': scene.step.name, 'picked': scene.pickedId});
  }

  @override
  bool canSpare(Player player) => player == me && !player.isOut;

  @override
  void setSpared(Player player, {required bool isSpared}) {
    if (canSpare(player)) _send({'do': 'spare', 'on': isSpared});
  }
}
