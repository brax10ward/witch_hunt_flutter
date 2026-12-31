import 'package:witch_hunt_flutter/narration/clip_player.dart';
import 'package:witch_hunt_flutter/narration/line.dart';
import 'package:witch_hunt_flutter/narration/voice.dart';

/// The app's narrator, from the recordings in assets/voice.
class RecordedVoice implements Voice {
  RecordedVoice({ClipPlayer? player}) : _player = player ?? ClipPlayer();

  final ClipPlayer _player;

  @override
  Future<void> prepare() => _player.prepare([
    for (final line in Line.values) line.asset,
    // Every phase starts with this line. Browsers only allow the first sound
    // right after a tap, which leaves no time to load it then.
  ], first: Line.closeEyes.asset);

  @override
  void unlock() => _player.unlock();

  @override
  Future<void> cue(Line line) => _player.cue(line.asset);

  @override
  Future<void> say(Line line) => _player.play(line.asset);

  @override
  Future<void> stop() => _player.stop();
}
