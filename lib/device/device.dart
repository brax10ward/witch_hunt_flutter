import 'package:witch_hunt_flutter/device/device_native.dart'
    if (dart.library.js_interop) 'package:witch_hunt_flutter/device/device_web.dart'
    as platform;

/// What the Dawn and the Night need from the phone besides a voice. Everything
/// here is a help, not a need: if the phone refuses, the game goes on.
abstract interface class Device {
  factory Device() = platform.PlatformDevice;

  /// Plays wind until [stopWind]. Browsers only allow this right after a tap.
  void startWind();

  void stopWind();

  /// Gets permission to play wind later. Call this from a tap.
  void unlock();

  /// Stops the screen from locking until [letSleep].
  void keepAwake();

  void letSleep();

  /// Offers to send an address to someone, or copies it.
  void share(Uri address);
}
