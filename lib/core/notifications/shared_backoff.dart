import 'dart:math';

import 'package:app_util/app_util.dart' show JitterBackoff;
import 'package:clock/clock.dart';

/// The reconnect delays of one server among several watched by one service. At the
/// longest delay all of them try at the same moments, so that three servers that are
/// down wake the phone as often as one (docs/10-foreground-service.md, "Several
/// servers"). Until then, and with one server, it is the plain backoff.
class SharedBackoff extends JitterBackoff {
  SharedBackoff({required this._several, super.random});

  final bool Function() _several;

  /// Where this process's moments fall, so that phones do not meet at the server.
  static final int _phase = Random().nextInt(1 << 20);

  @override
  Duration nextDelay() {
    final atLongest = base * (1 << attempt.clamp(0, 30)) >= cap;
    final jittered = super.nextDelay();
    if (!atLongest || !_several()) return jittered;
    final every = cap.inMilliseconds;
    final into = (clock.now().millisecondsSinceEpoch + _phase) % every;
    return Duration(milliseconds: every - into);
  }
}
