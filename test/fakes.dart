import 'package:witch_hunt_flutter/game/game_store.dart';
import 'package:witch_hunt_flutter/narrator.dart';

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
  final List<String> spoken = [];

  @override
  Future<void> say(String line) async => spoken.add(line);
}
