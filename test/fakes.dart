import 'dart:async';
import 'dart:convert';

import 'package:witch_hunt_flutter/device/device.dart';
import 'package:witch_hunt_flutter/game/store.dart';
import 'package:witch_hunt_flutter/narration/line.dart';
import 'package:witch_hunt_flutter/narration/narrator.dart';
import 'package:witch_hunt_flutter/net/net.dart';

class FakeStore implements Store {
  FakeStore([String? game]) {
    if (game != null) saved[Memory.game] = game;
  }

  final Map<Memory, String> saved = {};

  @override
  Future<String?> read(Memory memory) async => saved[memory];

  @override
  Future<void> write(Memory memory, String? text) async =>
      text == null ? saved.remove(memory) : saved[memory] = text;
}

class BrokenStore implements Store {
  @override
  Future<String?> read(Memory memory) => throw StateError('no storage');

  @override
  Future<void> write(Memory memory, String? text) =>
      throw StateError('no storage');
}

class SilentNarrator implements Narrator {
  final List<Line> said = [];
  bool isUnlocked = false;

  @override
  Duration Function(Line line)? onLine;

  @override
  void Function()? onHush;

  @override
  void unlock() => isUnlocked = true;

  @override
  Future<void> say(Line line, {Duration after = Duration.zero}) async {
    onLine?.call(line);
    said.add(line);
  }

  @override
  Future<void> hush() async => onHush?.call();
}

class FakeDevice implements Device {
  bool isWindy = false;
  bool isAwake = false;
  int gusts = 0;

  @override
  void startWind() {
    isWindy = true;
    gusts++;
  }

  @override
  void stopWind() => isWindy = false;

  @override
  void keepAwake() => isAwake = true;

  @override
  void unlock() {}

  Uri? shared;

  @override
  void letSleep() => isAwake = false;

  @override
  void share(Uri address) => shared = address;
}

/// Does what server/worker.js does, without the internet.
class FakeNet implements Net {
  final Map<String, FakeRoom> rooms = {};
  bool isDown = false;

  /// The host's phone lost its signal, and nobody has noticed.
  bool isMute = false;

  /// Everything that was shown to guests, to check for secrets.
  final List<String> shown = [];

  @override
  Future<String> post(Uri address) async {
    if (isDown) throw StateError('offline');
    final code = ['BCDFG', 'HJKLM', 'NPRST'][rooms.length];
    rooms[code] = FakeRoom(this);
    return jsonEncode({'code': code, 'key': 'key-$code'});
  }

  @override
  Wire connect(
    Uri address, {
    required void Function() onOpen,
    required void Function(String text) onText,
    required void Function(int code, String reason) onClosed,
  }) {
    final phone = FakeWire(
      rooms[address.pathSegments.last],
      address.queryParameters['guest'],
      onText,
      onClosed,
    );
    scheduleMicrotask(() {
      if (isDown) return phone.drop(1006, '');
      final room = phone.room;
      if (room == null) return phone.drop(4000, 'no such table');
      onOpen();
      room.join(phone);
    });
    return phone;
  }

  /// Cuts every connection, as when phones lock.
  void drop() {
    for (final room in rooms.values) {
      for (final phone in [...room.phones]) {
        phone.drop(1006, '');
      }
    }
  }
}

class FakeRoom {
  FakeRoom(this.net);

  final FakeNet net;
  final List<FakeWire> phones = [];
  String? shown;

  Iterable<FakeWire> get guests => phones.where((p) => p.guest != null);

  void join(FakeWire phone) {
    phones.add(phone);
    if (phone.guest == null) {
      tell(guests, {'t': 'host', 'on': true});
    } else {
      phone.hear(
        jsonEncode({'t': 'host', 'on': phones.any((p) => p.guest == null)}),
      );
      if (shown case final shown?) phone.hear(shown);
    }
    count();
  }

  void leave(FakeWire phone) {
    if (!phones.remove(phone)) return;
    if (phone.guest == null) tell(guests, {'t': 'host', 'on': false});
    count();
  }

  void count() => tell(phones.where((p) => p.guest == null), {
    't': 'guests',
    'ids': [for (final phone in guests) phone.guest],
  });

  void tell(Iterable<FakeWire> to, Map<String, Object?> message) {
    for (final phone in [...to]) {
      phone.hear(jsonEncode(message));
    }
  }

  void receive(FakeWire from, String text) {
    final message = jsonDecode(text) as Map<String, Object?>;
    final isHost = from.guest == null;
    if (isHost && net.isMute) return;
    switch (message['t']) {
      case 'show' when isHost:
        shown = text;
        net.shown.add(text);
        for (final guest in [...guests]) {
          guest.hear(text);
        }
      case 'tell' when isHost:
        tell(guests.where((p) => p.guest == message['to']), {
          't': 'told',
          'm': message['m'],
        });
      case 'all' when isHost:
        tell(guests, {'t': 'told', 'm': message['m']});
      case 'close' when isHost:
        net.rooms.removeWhere((_, room) => room == this);
        for (final phone in [...phones]) {
          phone.drop(4002, 'closed');
        }
      case 'do' when !isHost:
        tell(phones.where((p) => p.guest == null), {
          't': 'do',
          'from': from.guest,
          'a': message['a'],
        });
    }
  }
}

class FakeWire implements Wire {
  FakeWire(this.room, this.guest, this.onText, this.onClosed);

  final FakeRoom? room;
  final String? guest;
  final void Function(String text) onText;
  final void Function(int code, String reason) onClosed;
  bool isOpen = true;

  void hear(String text) => scheduleMicrotask(() {
    if (isOpen) onText(text);
  });

  void drop(int code, String reason) {
    if (!isOpen) return;
    isOpen = false;
    room?.leave(this);
    onClosed(code, reason);
  }

  @override
  void send(String text) {
    if (!isOpen) return;
    if (text == 'ping') return hear('pong');
    room?.receive(this, text);
  }

  @override
  void close() {
    isOpen = false;
    room?.leave(this);
  }
}
