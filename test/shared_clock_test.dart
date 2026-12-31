import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:witch_hunt_flutter/net/shared_clock.dart';

void main() {
  test('phones agree on a moment, whatever their clocks say', () {
    // The host's clock is 5 seconds behind this one. Messages take 40 ms, but
    // this phone is busy and notices most of them late.
    const int behind = 5000;
    final start = DateTime(2026, 12, 31, 20);
    int host(int ms) => start.millisecondsSinceEpoch + ms - behind;
    T at<T>(int ms, T Function() run) =>
        withClock(Clock.fixed(start.add(Duration(milliseconds: ms))), run);

    final shared = SharedClock();
    const transit = Duration(milliseconds: 40);
    at(400, () => shared.heard(sent: host(0), transit: transit));
    at(1040, () => shared.heard(sent: host(1000), transit: transit));
    at(2300, () => shared.heard(sent: host(2000), transit: transit));

    // Sent at 3000 to be said at 3700, and noticed at 3350.
    final wait = at(3350, () {
      shared.heard(sent: host(3000), transit: transit);
      return shared.until(host(3700));
    });
    expect(wait, const Duration(milliseconds: 350));
  });

  test('a moment that has passed is now', () {
    final shared = SharedClock();
    final now = SharedClock.now();
    shared.heard(sent: now, transit: Duration.zero);
    expect(shared.until(now - 500), Duration.zero);
  });
}
