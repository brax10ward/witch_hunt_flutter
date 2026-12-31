import 'dart:async';

import 'package:clock/clock.dart';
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

  /// Hears about each line just before it's said, and can ask the narrator to
  /// wait so that other phones can say it at the same moment.
  Duration Function(Line line)? onLine;

  /// Hears when the narrator is told to be quiet.
  void Function()? onHush;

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
  ///
  /// With [after], the line is loaded now and starts after that long.
  Future<void> say(Line line, {Duration after = Duration.zero}) {
    final int scene = _scene;
    final DateTime start = clock.now().add(after);
    return _queue = _queue.then((_) async {
      if (scene == _scene) await _say(line, start);
    });
  }

  /// Stops talking and forgets the lines still waiting. A line asked for right
  /// after this is said as usual.
  Future<void> hush() async {
    _scene++;
    onHush?.call();
    for (final voice in _voices) {
      await _stop(voice);
    }
  }

  /// Gets permission to make sound. Call this from a tap.
  void unlock() {
    for (final voice in _voices) {
      voice.unlock();
    }
  }

  Future<void> _say(Line line, DateTime start) async {
    final int scene = _scene;
    if (onLine?.call(line) case final Duration wait when wait > Duration.zero) {
      start = clock.now().add(wait);
    }
    final Duration left = start.difference(clock.now());
    if (left > Duration.zero) {
      try {
        await Future.wait([
          Future<void>.delayed(left),
          if (_voices.isNotEmpty) _voices.first.cue(line),
        ]);
      } catch (error) {
        debugPrint('Narrator: could not prepare: $error');
      }
      if (scene != _scene) return;
    }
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
