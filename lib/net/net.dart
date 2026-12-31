import 'package:witch_hunt_flutter/net/net_native.dart'
    if (dart.library.js_interop) 'package:witch_hunt_flutter/net/net_web.dart'
    as platform;

/// The two things the app needs from the internet.
abstract interface class Net {
  factory Net() = platform.PlatformNet;

  /// Sends an empty POST and returns the answer. Throws unless it succeeded.
  Future<String> post(Uri address);

  /// Opens a WebSocket. [onClosed] is called exactly once, also if it never
  /// opened.
  Wire connect(
    Uri address, {
    required void Function() onOpen,
    required void Function(String text) onText,
    required void Function(int code, String reason) onClosed,
  });
}

/// An open WebSocket.
abstract interface class Wire {
  void send(String text);
  void close();
}
