import 'package:witch_hunt_flutter/device/device.dart';

/// The iPhone app doesn't do these yet.
class PlatformDevice implements Device {
  @override
  void startWind() {}

  @override
  void stopWind() {}

  @override
  void unlock() {}

  @override
  void keepAwake() {}

  @override
  void letSleep() {}

  @override
  void share(Uri address) {}
}
