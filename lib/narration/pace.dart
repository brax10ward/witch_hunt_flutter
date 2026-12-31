import 'package:witch_hunt_flutter/narration/line.dart';
import 'package:witch_hunt_flutter/narration/narrator.dart';

/// The time people get to close or open their eyes before the next line.
const Duration beat = Duration(milliseconds: 1500);

extension Pace on Narrator {
  /// Says [line], then gives everyone a [beat] to do it.
  Future<void> sayAndPause(Line line) async {
    await say(line);
    await Future<void>.delayed(beat);
  }
}
