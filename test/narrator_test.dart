import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:witch_hunt_flutter/narrator.dart';

/// Records what it's asked to say. Each line finishes only when the test says.
class FakeTts implements FlutterTts {
  final List<String> spoken = [];
  final List<Completer<dynamic>> lines = [];
  void Function(dynamic)? onError;
  int stops = 0;

  @override
  Future<dynamic> awaitSpeakCompletion(bool awaitCompletion) async => 1;

  @override
  void setErrorHandler(ErrorHandler handler) => onError = handler;

  @override
  Future<dynamic> speak(String text, {bool focus = false}) {
    spoken.add(text);
    lines.add(Completer<dynamic>());
    return lines.last.future;
  }

  @override
  Future<dynamic> stop() async => stops++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('a line waits for the one before it', () {
    fakeAsync((async) {
      final tts = FakeTts();
      final narrator = Narrator(tts: tts);

      narrator.say('one');
      narrator.say('two');
      async.flushMicrotasks();
      expect(tts.spoken, ['one']);

      tts.lines.first.complete();
      async.flushMicrotasks();
      expect(tts.spoken, ['one', 'two']);
      expect(tts.stops, 0);
    });
  });

  test('a reported error moves on to the next line', () {
    fakeAsync((async) {
      final tts = FakeTts();
      final narrator = Narrator(tts: tts);

      narrator.say('one');
      narrator.say('two');
      async.flushMicrotasks();
      tts.onError!('not-allowed');
      async.flushMicrotasks();

      expect(tts.spoken, ['one', 'two']);
    });
  });

  test('speech that throws moves on to the next line', () {
    fakeAsync((async) {
      final tts = FakeTts();
      final narrator = Narrator(tts: tts);

      narrator.say('one');
      narrator.say('two');
      async.flushMicrotasks();
      tts.lines.first.completeError(StateError('no voice'));
      async.flushMicrotasks();

      expect(tts.spoken, ['one', 'two']);
    });
  });

  test('a line that never reports back is stopped after its time limit', () {
    fakeAsync((async) {
      final tts = FakeTts();
      final narrator = Narrator(tts: tts);
      var finished = false;

      narrator.say('one').then((_) => finished = true);
      narrator.say('two');
      async.elapse(Narrator.timeLimit('one') - const Duration(milliseconds: 1));
      expect(finished, isFalse);

      async.elapse(const Duration(milliseconds: 1));
      expect(finished, isTrue);
      expect(tts.stops, 1);
      expect(tts.spoken, ['one', 'two']);
    });
  });
}
