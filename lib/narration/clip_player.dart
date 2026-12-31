import 'package:witch_hunt_flutter/narration/clip_player_native.dart'
    if (dart.library.js_interop) 'package:witch_hunt_flutter/narration/clip_player_web.dart'
    as platform;

/// Plays short sounds from the app's assets, one at a time.
abstract interface class ClipPlayer {
  factory ClipPlayer() = platform.PlatformClipPlayer;

  /// Loads the sounds. [first] will be able to start immediately.
  Future<void> prepare(List<String> assets, {required String first});

  /// Gets permission to play sounds later. Call this from a tap.
  void unlock();

  /// Makes [asset] the next sound, so that it can start immediately.
  Future<void> cue(String asset);

  /// Plays a sound to its end. Throws if it can't be played.
  Future<void> play(String asset);

  /// Stops the sound, which completes [play].
  Future<void> stop();
}
