import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:witch_hunt_flutter/narration/line.dart';
import 'package:witch_hunt_flutter/narration/voice.dart';

/// Reads the moderator's lines aloud, one at a time and in order.
///
/// Share one narrator across the app: separate ones can't queue behind each
/// other.
///
/// It tries each of its voices until one works, and it gives up on a line that
/// takes far too long. A night must never get stuck because of sound.
class Narrator {
  Narrator({required List<Voice> voices}) : _voices = [...voices] {
    _queue = _prepare();
  }

  final List<Voice> _voices;
  late Future<void> _queue;

  /// Counts up when the lines still waiting are called off.
  int _scene = 0;

  Future<void> _prepare() async {
    for (final voice in [..._voices]) {
      try {
        await voice.prepare().timeout(const Duration(seconds: 15));
      } catch (error) {
        debugPrint('Narrator: ${voice.runtimeType} is not available: $error');
        _voices.remove(voice);
      }
    }
  }

  /// Says [line] after any earlier lines. Completes when it's been said, or
  /// when it's clear that it won't be. Never throws.
  Future<void> say(Line line) {
    final int scene = _scene;
    return _queue = _queue.then((_) async {
      if (scene == _scene) await _say(line);
    });
  }

  /// Stops talking and forgets the lines still waiting. A line asked for right
  /// after this is said as usual.
  Future<void> hush() async {
    _scene++;
    for (final voice in _voices) {
      await _stop(voice);
    }
  }

  Future<void> _say(Line line) async {
    final int scene = _scene;
    for (final voice in [..._voices]) {
      if (scene != _scene) return;
      try {
        await voice.say(line).timeout(timeLimit(line));
        return;
      } on TimeoutException {
        // Too late for another voice: most of the line may have been heard.
        await _stop(voice);
        return;
      } catch (error) {
        debugPrint('Narrator: ${voice.runtimeType} failed: $error');
      }
    }
  }

  Future<void> _stop(Voice voice) async {
    try {
      await voice.stop();
    } catch (error) {
      debugPrint('Narrator: could not stop ${voice.runtimeType}: $error');
    }
  }

  /// Comfortably longer than a slow voice needs for [line].
  @visibleForTesting
  static Duration timeLimit(Line line) =>
      Duration(milliseconds: 4000 + 130 * line.words.length);
}
