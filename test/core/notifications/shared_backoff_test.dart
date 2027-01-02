import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:app_util/app_util.dart' show JitterBackoff;
import 'package:bambuddy_mobile/core/api/ws_client.dart';
import 'package:bambuddy_mobile/core/notifications/shared_backoff.dart';
import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

/// Refused at once, or never answered.
class _Dead implements WsConnection {
  _Dead({required this.silent});

  final bool silent;

  @override
  Future<void> get ready => silent
      ? Completer<void>().future
      : Future.error(const SocketException('refused'));
  @override
  Stream<dynamic> get stream => const Stream.empty();
  @override
  void send(String data) {}
  @override
  Future<void> close() async {}
  @override
  int? get closeCode => null;
  @override
  String? get closeReason => null;
}

/// How many separate moments in an hour [servers] that are down have something to
/// do, after the first minutes.
int _wakeUps({
  required int servers,
  required bool silent,
  required bool shared,
}) => fakeAsync((async) {
  final moments = <int>{};
  var settled = false;
  final clients = [
    for (var n = 0; n < servers; n++)
      WsClient(
        url: Uri.parse('ws://s$n'),
        authHeaders: () async => const {},
        backoff: shared
            ? SharedBackoff(
                several: () => servers > 1,
                random: Random(n).nextDouble,
              )
            : JitterBackoff(random: Random(n).nextDouble),
        connect: (_, _) {
          if (settled) moments.add(clock.now().millisecondsSinceEpoch ~/ 1000);
          return _Dead(silent: silent);
        },
      )..start(),
  ];
  async.elapse(const Duration(minutes: 5));
  settled = true;
  async.elapse(const Duration(hours: 1));
  for (final client in clients) {
    client.dispose();
  }
  return moments.length;
}, initialTime: DateTime.utc(2027));

void main() {
  for (final silent in [false, true]) {
    test('three servers that ${silent ? 'never answer' : 'refuse'} wake the '
        'phone no more than one does', () {
      final one = _wakeUps(servers: 1, silent: silent, shared: true);
      final three = _wakeUps(servers: 3, silent: silent, shared: true);
      final apart = _wakeUps(servers: 3, silent: silent, shared: false);
      printOnFailure('one $one, three $three, three apart $apart');
      // Twice a minute, whatever the number.
      expect(three, inInclusiveRange(119, 121));
      expect(three, lessThan(one * 1.1));
      expect(apart, greaterThan(2 * three));
    });
  }

  test('one server alone has the plain backoff', () {
    double random() => 0.5;
    final plain = JitterBackoff(random: random);
    final shared = SharedBackoff(several: () => false, random: random);
    for (var n = 0; n < 12; n++) {
      expect(shared.nextDelay(), plain.nextDelay());
    }
  });

  test('several are as quick as one until the longest delay', () {
    final shared = SharedBackoff(several: () => true, random: () => 0.5);
    expect(
      [for (var n = 0; n < 5; n++) shared.nextDelay().inMilliseconds],
      [500, 1000, 2000, 4000, 8000],
    );
    expect(shared.nextDelay(), lessThanOrEqualTo(const Duration(seconds: 30)));
    shared.reset();
    expect(shared.nextDelay().inMilliseconds, 500);
  });
}
