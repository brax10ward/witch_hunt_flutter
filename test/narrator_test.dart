import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:witch_hunt_flutter/narration/line.dart';
import 'package:witch_hunt_flutter/narration/narrator.dart';
import 'package:witch_hunt_flutter/narration/phone_voice.dart';
import 'package:witch_hunt_flutter/narration/voice.dart';

/// Records what it's asked to say. Each line finishes only when the test says.
class FakeVoice implements Voice {
  FakeVoice({this.isMissing = false});

  final bool isMissing;
  final List<Line> said = [];
  Completer<void> line = Completer();
  int stops = 0;

  @override
  Future<void> prepare() async {
    if (isMissing) throw StateError('missing');
  }

  final List<Line> cued = [];
  bool isUnlocked = false;

  @override
  void unlock() => isUnlocked = true;

  @override
  Future<void> cue(Line line) async => cued.add(line);

  @override
  Future<void> say(Line line) {
    said.add(line);
    return (this.line = Completer()).future;
  }

  @override
  Future<void> stop() async {
    stops++;
    if (!line.isCompleted) line.complete();
  }
}

class FakeTts implements FlutterTts {
  void Function(dynamic)? onError;

  @override
  void setErrorHandler(ErrorHandler handler) => onError = handler;

  @override
  Future<dynamic> speak(String text, {bool focus = false}) =>
      Completer<dynamic>().future;

  @override
  Future<dynamic> stop() async => 1;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const first = Line.closeEyes;
  const second = Line.giveBlackCat;

  test('a line waits for the one before it', () {
    fakeAsync((async) {
      final voice = FakeVoice();
      final narrator = Narrator(voices: [voice]);
      narrator.say(first);
      narrator.say(second);
      async.flushMicrotasks();
      expect(voice.said, [first]);

      voice.line.complete();
      async.flushMicrotasks();
      expect(voice.said, [first, second]);
      expect(voice.stops, 0);
    });
  });

  test('another voice takes over a line that fails', () {
    fakeAsync((async) {
      final recorded = FakeVoice(), phone = FakeVoice();
      final narrator = Narrator(voices: [recorded, phone]);
      narrator.say(first);
      async.flushMicrotasks();
      expect(phone.said, isEmpty);

      recorded.line.completeError(StateError('not allowed'));
      async.flushMicrotasks();
      expect(phone.said, [first]);
    });
  });

  test('a voice that is missing is left out', () {
    fakeAsync((async) {
      final recorded = FakeVoice(isMissing: true), phone = FakeVoice();
      Narrator(voices: [recorded, phone]).say(first);
      async.flushMicrotasks();
      expect(recorded.said, isEmpty);
      expect(phone.said, [first]);
    });
  });

  test('the game goes on when every voice fails', () {
    fakeAsync((async) {
      final voice = FakeVoice();
      final narrator = Narrator(voices: [voice]);
      var isDone = false;
      narrator.say(first).then((_) => isDone = true);
      async.flushMicrotasks();
      voice.line.completeError(StateError('broken'));
      async.flushMicrotasks();
      expect(isDone, isTrue);
    });
  });

  test('a line that never ends is cut off, and not said twice', () {
    fakeAsync((async) {
      final recorded = FakeVoice(), phone = FakeVoice();
      final narrator = Narrator(voices: [recorded, phone]);
      var isDone = false;
      narrator.say(first).then((_) => isDone = true);
      async.elapse(Narrator.timeLimit(first) - const Duration(milliseconds: 1));
      expect(isDone, isFalse);
      async.elapse(const Duration(milliseconds: 1));
      expect(isDone, isTrue);
      expect(recorded.stops, 1);
      expect(phone.said, isEmpty);
    });
  });

  test('hush stops the line and drops the ones waiting', () {
    fakeAsync((async) {
      final voice = FakeVoice();
      final narrator = Narrator(voices: [voice]);
      narrator.say(first);
      narrator.say(second);
      async.flushMicrotasks();

      narrator.hush();
      narrator.say(Line.openEyes);
      async.flushMicrotasks();
      expect(voice.said, [first, Line.openEyes]);
    });
  });

  test('a line can be loaded first and started later', () {
    fakeAsync((async) {
      final voice = FakeVoice();
      Narrator(voices: [voice])
          .say(first, after: const Duration(milliseconds: 500));
      async.elapse(const Duration(milliseconds: 499));
      expect(voice.cued, [first]);
      expect(voice.said, isEmpty);
      async.elapse(const Duration(milliseconds: 1));
      expect(voice.said, [first]);
    });
  });

  test('others hear about a line in time to say it too', () {
    fakeAsync((async) {
      final voice = FakeVoice();
      final announced = <Line>[];
      final narrator = Narrator(voices: [voice])
        ..onLine = (line) {
          announced.add(line);
          return const Duration(milliseconds: 600);
        };
      narrator.say(first);
      async.elapse(const Duration(milliseconds: 599));
      expect(announced, [first]);
      expect(voice.said, isEmpty);
      async.elapse(const Duration(milliseconds: 1));
      expect(voice.said, [first]);
    });
  });

  test('the phone voice reports a failure the plugin only mentions', () {
    fakeAsync((async) {
      final tts = FakeTts();
      final voice = PhoneVoice(tts: tts);
      Object? error;
      voice.say(first).catchError((Object e) => error = e);
      tts.onError!('synthesis-failed');
      async.flushMicrotasks();
      expect(error, isA<StateError>());
    });
  });

  test('every line has a recording', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final line in Line.values) {
      final data = await rootBundle.load(line.asset);
      expect(data.lengthInBytes, greaterThan(10000), reason: line.asset);
    }
  });
}
