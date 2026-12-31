import 'package:witch_hunt_flutter/narration/line.dart';

/// Something that can say a line out loud.
abstract interface class Voice {
  /// Gets ready, so that the first line can start as soon as it's asked for.
  Future<void> prepare();

  /// Asks for permission to make sound. Browsers only give it in answer to a
  /// tap, so this has to be called from one.
  void unlock();

  /// Loads [line], so that [say] can start it without a delay.
  Future<void> cue(Line line);

  /// Says [line], and completes when it's finished. Throws if it can't.
  Future<void> say(Line line);

  /// Stops in the middle of a line.
  Future<void> stop();
}
