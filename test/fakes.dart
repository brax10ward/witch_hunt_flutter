import 'package:witch_hunt_flutter/game/game_store.dart';
import 'package:witch_hunt_flutter/narration/line.dart';
import 'package:witch_hunt_flutter/narration/narrator.dart';

class FakeStore implements GameStore {
  FakeStore([this.saved]);

  String? saved;

  @override
  Future<String?> read() async => saved;

  @override
  Future<void> write(String game) async => saved = game;
}

class BrokenStore implements GameStore {
  @override
  Future<String?> read() => throw StateError('no storage');

  @override
  Future<void> write(String game) => throw StateError('no storage');
}

class SilentNarrator implements Narrator {
  final List<Line> said = [];

  @override
  Future<void> say(Line line) async => said.add(line);

  @override
  Future<void> hush() async {}
}
