import 'package:witch_hunt_flutter/narration/clip_player.dart';

/// The iPhone app doesn't play the recordings yet. Until it does, this makes
/// the narrator use the phone's own voice there.
class PlatformClipPlayer implements ClipPlayer {
  @override
  Future<void> prepare(List<String> assets, {required String first}) =>
      throw UnsupportedError('Recordings only play in the web app so far');

  @override
  void unlock() {}

  @override
  Future<void> cue(String asset) async {}

  @override
  Future<void> play(String asset) =>
      throw UnsupportedError('Recordings only play in the web app so far');

  @override
  Future<void> stop() async {}
}
