import 'dart:async';

import 'package:app_news_core/app_news_core.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bambuddy_mobile/core/news/news_background_refresh.dart';

void main() {
  late int asked;
  late bool on;
  late List<Object> failures;

  NewsBackgroundRefresh make({Duration every = const Duration(hours: 1)}) =>
      NewsBackgroundRefresh(
        every: every,
        enabled: () async => on,
        openClient: () async => NewsClient(
          appId: 'test',
          keys: const [],
          bases: [Uri.parse('https://news.example')],
          transport:
              (uri, {etag, required maxBytes, onProgress, cancel}) async {
                asked++;
                throw const TransportException('offline');
              },
          store: MemoryNewsStateStore(),
          now: DateTime.now,
        ),
        onFailure: failures.add,
      );

  setUp(() {
    asked = 0;
    on = true;
    failures = [];
  });

  test('asks the host once an hour and not before', () {
    fakeAsync((async) {
      final r = make()..start();
      async.elapse(const Duration(minutes: 59));
      expect(asked, 0);
      async.elapse(const Duration(minutes: 1));
      expect(asked, 1);
      async.elapse(const Duration(hours: 2));
      expect(asked, 3);
      r.stop();
    });
  });

  test('does not ask while the switch is off, and notices it turn on', () {
    fakeAsync((async) {
      on = false;
      final r = make()..start();
      async.elapse(const Duration(hours: 2));
      expect(asked, 0);
      on = true;
      async.elapse(const Duration(hours: 1));
      expect(asked, 1);
      r.stop();
    });
  });

  test('stop ends the asking, and start twice is one timer', () {
    fakeAsync((async) {
      final r = make()
        ..start()
        ..start();
      async.elapse(const Duration(hours: 1));
      expect(asked, 1);
      r.stop();
      async.elapse(const Duration(hours: 3));
      expect(asked, 1);
    });
  });

  test('an unreachable host is reported by the client, not thrown', () async {
    await make().tick();
    expect(asked, 1);
    expect(failures, isEmpty);
  });

  test(
    'a client that cannot be opened is reported and the next tick runs',
    () async {
      var open = 0;
      final r = NewsBackgroundRefresh(
        enabled: () async => true,
        openClient: () async {
          open++;
          throw StateError('no directory');
        },
        onFailure: failures.add,
      );
      await r.tick();
      await r.tick();
      expect(open, 2);
      expect(failures, hasLength(2));
      expect(failures.first, isA<StateError>());
    },
  );

  test('a tick that is still running is not started again', () async {
    var open = 0;
    final gate = Completer<void>();
    final r = NewsBackgroundRefresh(
      enabled: () async => true,
      openClient: () async {
        open++;
        await gate.future;
        throw StateError('stop');
      },
      onFailure: failures.add,
    );
    final first = r.tick();
    await r.tick();
    expect(open, 1);
    gate.complete();
    await first;
  });

  test('stopped while the switch is being read: no client is opened', () async {
    var open = 0;
    final gate = Completer<bool>();
    final r = NewsBackgroundRefresh(
      enabled: () => gate.future,
      openClient: () async {
        open++;
        throw StateError('must not be reached');
      },
      onFailure: failures.add,
    );
    final tick = r.tick();
    r.stop();
    gate.complete(true);
    await tick;
    expect(open, 0);
    expect(failures, isEmpty);
  });
}
