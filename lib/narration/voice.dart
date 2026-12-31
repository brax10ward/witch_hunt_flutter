import 'package:witch_hunt_flutter/narration/line.dart';

/// Something that can say a line out loud.
abstract interface class Voice {
  /// Gets ready, so that the first line can start as soon as it's asked for.
  Future<void> prepare();

  /// Says [line], and completes when it's finished. Throws if it can't.
  Future<void> say(Line line);

  /// Stops in the middle of a line.
  Future<void> stop();
}
