import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:witch_hunt_flutter/narration/line.dart';
import 'package:witch_hunt_flutter/narration/voice.dart';

/// The phone's or browser's own voice.
class PhoneVoice implements Voice {
  PhoneVoice({FlutterTts? tts}) : _tts = tts ?? FlutterTts() {
    // On the web, the plugin reports a failure only here.
    _tts.setErrorHandler((dynamic message) {
      final Completer<void>? line = _line;
      if (line != null && !line.isCompleted) {
        line.completeError(StateError('$message'));
      }
    });
  }

  final FlutterTts _tts;
  Completer<void>? _line;

  @override
  Future<void> prepare() async => _tts.awaitSpeakCompletion(true);

  @override
  void unlock() {}

  @override
  Future<void> cue(Line line) async {}

  @override
  Future<void> say(Line line) {
    final Completer<void> done = _line = Completer<void>();
    unawaited(
      _tts
          .speak(line.words)
          .then<void>(
            (_) {
              if (!done.isCompleted) done.complete();
            },
            onError: (Object error) {
              if (!done.isCompleted) done.completeError(error);
            },
          ),
    );
    return done.future;
  }

  @override
  Future<void> stop() async {
    final Completer<void>? line = _line;
    if (line != null && !line.isCompleted) line.complete();
    await _tts.stop();
  }
}
