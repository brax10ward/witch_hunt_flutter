import 'package:clock/clock.dart';

/// Works out what time it is here when it's a certain time on the host's phone.
///
/// Phones' clocks disagree, and messages arrive late by different amounts,
/// especially on a phone that's busy. The message that took the least time says
/// the most about the difference between the clocks.
class SharedClock {
  final List<int> _differences = [];

  static int now() => clock.now().millisecondsSinceEpoch;

  /// Notes a message that the host sent at [sent] by its own clock. It can't
  /// have taken less time than [transit].
  void heard({required int sent, required Duration transit}) {
    _differences.add(now() - sent - transit.inMilliseconds);
    if (_differences.length > 40) _differences.removeAt(0);
  }

  /// How long until it's [time] by the host's clock.
  Duration until(int time) {
    if (_differences.isEmpty) return Duration.zero;
    final int difference = _differences.reduce((a, b) => a < b ? a : b);
    final int left = time + difference - now();
    return Duration(milliseconds: left.clamp(0, 5000));
  }
}
