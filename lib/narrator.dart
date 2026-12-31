import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Reads the moderator's lines aloud, one at a time and in order.
///
/// Share one narrator across the app: separate ones can't queue behind each
/// other.
///
/// Lines are queued here because the speech plugin can drop a line that arrives
/// while another is still being spoken, and on the web it never reports back
/// when speech fails. Without the queue and the time limit, a night could lose
/// an instruction or get stuck.
class Narrator {
  Narrator({FlutterTts? tts}) : _tts = tts ?? FlutterTts() {
    _tts.setErrorHandler((dynamic message) {
      debugPrint('Narrator: speech failed: $message');
      _finishLine();
    });
    _queue = _setUp();
  }

  final FlutterTts _tts;
  late Future<void> _queue;
  Completer<void>? _line;

  Future<void> _setUp() async {
    try {
      await _tts.awaitSpeakCompletion(true);
    } catch (error) {
      debugPrint('Narrator: speech is not available: $error');
    }
  }

  /// Speaks [line] after any earlier lines. Completes when it has been spoken,
  /// or when it's clear that it won't be. Never throws.
  Future<void> say(String line) => _queue = _queue.then((_) => _speak(line));

  Future<void> _speak(String line) async {
    final Completer<void> done = _line = Completer<void>();

    unawaited(
      _tts
          .speak(line)
          .then<void>(
            (_) => _finish(done),
            onError: (Object error) {
              debugPrint('Narrator: speech failed: $error');
              _finish(done);
            },
          ),
    );

    await done.future.timeout(timeLimit(line), onTimeout: _stop);
    _line = null;
  }

  /// Clears a line that never finished, so that it can't block the next one.
  Future<void> _stop() async {
    try {
      await _tts.stop();
    } catch (error) {
      debugPrint('Narrator: could not stop speech: $error');
    }
  }

  void _finishLine() {
    final Completer<void>? line = _line;
    if (line != null) _finish(line);
  }

  void _finish(Completer<void> line) {
    if (!line.isCompleted) line.complete();
  }

  /// Comfortably longer than a slow voice needs to read [line].
  @visibleForTesting
  static Duration timeLimit(String line) =>
      Duration(milliseconds: 3000 + 120 * line.length);
}
