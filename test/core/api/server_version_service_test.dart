import 'package:bambuddy_mobile/core/api/capabilities/server_flavor.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/core/api/server_version_service.dart';
import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import '../../helpers.dart';

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late ServerVersionService service;

  setUp(() {
    dio = testDio();
    adapter = mockServer(dio);
    service = ServerVersionService(dio);
  });

  /// Counts the requests that really left the app and answers them here.
  /// A counter inside `adapter.onGet(...)` counts route REGISTRATIONS — the
  /// handler is invoked once, when the route is declared — so it reads `1`
  /// whether the service asked once, twice or never.
  int Function() countingReplies(Response<dynamic> Function() reply) {
    var requests = 0;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests++;
          final staged = reply();
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: staged.statusCode,
              data: staged.data,
            ),
          );
        },
      ),
    );
    return () => requests;
  }

  void replyVersion(String version) => adapter.onGet(
    '/api/v1/updates/version',
    (server) =>
        server.reply(200, {'version': version, 'repo': 'maziggy/bambuddy'}),
  );

  test('reads the version and recognizes tri-state', () async {
    replyVersion('1.2.5.1');

    expect((await service.current())?.raw, '1.2.5.1');
    expect(
      (await service.current())?.supports(ServerFeature.triStateCalibration),
      isTrue,
    );
    expect(await service.reportedVersion(), '1.2.5.1');
    expect(service.cachedRaw, '1.2.5.1');
  });

  test('an older server: no tri-state', () async {
    replyVersion('0.2.4.9');

    expect(
      (await service.current())?.supports(ServerFeature.triStateCalibration),
      isFalse,
    );
  });

  test('asks once, then uses the remembered response', () async {
    final calls = countingReplies(
      () => Response(
        requestOptions: RequestOptions(),
        statusCode: 200,
        data: {'version': '1.2.5', 'repo': 'maziggy/bambuddy'},
      ),
    );

    await service.current();
    await service.current();
    await service.current();

    expect(
      calls(),
      1,
      reason: 'the version does not change without a server restart',
    );
  });

  test('concurrent calls share a single request', () async {
    final calls = countingReplies(
      () => Response(
        requestOptions: RequestOptions(),
        statusCode: 200,
        data: {'version': '1.2.5', 'repo': 'maziggy/bambuddy'},
      ),
    );

    await Future.wait([
      service.current(),
      service.current(),
      service.current(),
    ]);

    expect(calls(), 1);
  });

  test('cached: without a network call it does not guess', () async {
    replyVersion('1.2.5');
    expect(service.cached, isNull, reason: 'nothing is known before a read');

    await service.current();

    expect(service.cached?.raw, '1.2.5');
  });

  group('server does not answer with what we expect', () {
    test('HTTP error → no version, no exception', () async {
      adapter.onGet(
        '/api/v1/updates/version',
        (server) => server.reply(500, null),
      );

      expect(await service.current(), isNull);
      expect(await service.reportedVersion(), isNull);
    });

    test('404 (route moved) is also an answer, not a failure', () async {
      adapter.onGet(
        '/api/v1/updates/version',
        (server) => server.reply(404, null),
      );

      expect(await service.current(), isNull);
    });

    test('a non-version in the version field → no version', () async {
      replyVersion('not-a-version');

      expect(await service.current(), isNull);
    });

    test('a version this build cannot parse is still reported', () async {
      // What the capability table can compare and what a screen can print are
      // two questions: a numbering scheme from the future answers the second
      // one perfectly well, and telling the user nothing would be worse than
      // telling them what the server said.
      replyVersion('nightly-2026-09-11');

      expect(await service.current(), isNull);
      expect(await service.reportedVersion(), 'nightly-2026-09-11');
      expect(
        service.cached,
        isNull,
        reason: 'unparseable reaches no version row: the latch answers alone',
      );
    });

    test('a version that is not text is unknown, not a crash', () async {
      // Deliberately not stringified: `2` is not a version anyone can act on,
      // and printing it would put a number in the footer that matches no
      // release. Unknown is the honest answer; what matters is that the read
      // does not throw on the way to it.
      adapter.onGet(
        '/api/v1/updates/version',
        (server) =>
            server.reply(200, {'version': 2, 'repo': 'maziggy/bambuddy'}),
      );

      expect(await service.reportedVersion(), isNull);
    });

    test('body without a version field', () async {
      adapter.onGet(
        '/api/v1/updates/version',
        (server) => server.reply(200, {'repo': 'maziggy/bambuddy'}),
      );

      expect(await service.current(), isNull);
      expect(await service.reportedVersion(), isNull);
    });

    test('a failed read is not remembered permanently', () async {
      // A probe that hit a moment without a network must not disable a feature
      // for the whole session — otherwise one offline moment costs the feature
      // until the app restarts.
      final calls = countingReplies(
        () => Response(requestOptions: RequestOptions(), statusCode: 500),
      );

      await service.current();
      await service.current();

      expect(
        calls(),
        1,
        reason: 'inside the retry window it does not hit the server again',
      );
      expect(service.cached, isNull);
    });

    test('past the retry window the read is attempted again', () async {
      // The other half of the rule above, and the half that decides whether a
      // feature comes back at all: a probe that met a moment without a network
      // has to be retried once the window is out, not once the app restarts.
      final calls = countingReplies(
        () => Response(requestOptions: RequestOptions(), statusCode: 500),
      );

      final failedAt = DateTime(2026, 9, 3, 12);
      await withClock(Clock.fixed(failedAt), () async {
        await service.current();
        await service.current();
      });
      expect(calls(), 1, reason: 'inside the window the server is left alone');

      await withClock(
        Clock.fixed(failedAt.add(const Duration(minutes: 6))),
        () async {
          await service.current();
        },
      );
      expect(calls(), 2);
    });

    test('a regained contact retries at once, inside the window', () async {
      final calls = countingReplies(
        () => Response(requestOptions: RequestOptions(), statusCode: 500),
      );

      await service.current();
      service.forgetFailure();
      await service.current();

      expect(calls(), 2);
    });
  });

  test(
    'refresh reads again past a known version, and a failure keeps it',
    () async {
      var answer = '1.2.5.5';
      var fail = false;
      final requests = countingReplies(
        () => fail
            ? Response(requestOptions: RequestOptions(), statusCode: 502)
            : Response(
                requestOptions: RequestOptions(),
                statusCode: 200,
                data: {'version': answer, 'repo': 'maziggy/bambuddy'},
              ),
      );

      expect((await service.current())?.raw, '1.2.5.5');
      answer = '1.2.5.6';
      expect((await service.current())?.raw, '1.2.5.5', reason: 'cached');
      expect((await service.refresh())?.raw, '1.2.5.6');
      expect(service.cached?.raw, '1.2.5.6');

      fail = true;
      expect(await service.refresh(), isNull);
      expect(service.cached?.raw, '1.2.5.6');
      expect(requests(), 3);
    },
  );

  group('flavor', () {
    const printbuddy = {
      'version': '0.2.5.7b1',
      'display_version': '0.2.5.7b1 (6df5941)',
      'repo': 'vmhomelab/Printbuddy',
    };

    test(
      'a Printbuddy has no ServerVersion however well its number parses',
      () async {
        // `0.2.5.7b1` parses, and read as a Bambuddy number is a release that
        // predates most of the table.
        adapter.onGet(
          '/api/v1/updates/version',
          (s) => s.reply(200, printbuddy),
        );

        expect(await service.current(), isNull);
        expect(service.cached, isNull);
        expect((await service.identity())?.flavor, ServerFlavor.printbuddy);
      },
    );

    test(
      'and is named for the screen and the report, display string first',
      () async {
        adapter.onGet(
          '/api/v1/updates/version',
          (s) => s.reply(200, printbuddy),
        );

        expect(
          await service.reportedVersion(),
          'Printbuddy 0.2.5.7b1 (6df5941)',
        );
        expect(service.cachedRaw, 'Printbuddy 0.2.5.7b1 (6df5941)');
      },
    );

    test('a bambuddy keeps the bare string it always showed', () async {
      replyVersion('1.2.5.7');

      expect(await service.reportedVersion(), '1.2.5.7');
    });

    test(
      'an untrusted flavor is settled: it is not asked again for a version',
      () async {
        final requests = countingReplies(
          () => Response(
            requestOptions: RequestOptions(),
            statusCode: 200,
            data: printbuddy,
          ),
        );

        await service.current();
        await service.current();
        await service.reportedVersion();

        expect(requests(), 1);
      },
    );

    test('a bambuddy whose number does not parse is still retried', () async {
      final requests = countingReplies(
        () => Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: {'version': 'nightly', 'repo': 'maziggy/bambuddy'},
        ),
      );

      await service.current();
      service.forgetFailure();
      await service.current();

      expect(requests(), 2);
    });

    test('the flavor is announced once per change, not per read', () async {
      var answer = <String, Object?>{...printbuddy};
      final heard = <ServerFlavor>[];
      final listening = ServerVersionService(dio, onFlavor: heard.add);
      countingReplies(
        () => Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: answer,
        ),
      );

      await listening.identity();
      await listening.refreshIdentity();
      expect(heard, [ServerFlavor.printbuddy]);

      answer = {'version': '1.2.5.7', 'repo': 'maziggy/bambuddy'};
      await listening.refreshIdentity();
      expect(heard, [ServerFlavor.printbuddy, ServerFlavor.bambuddy]);
    });

    test('a failed or foreign answer announces nothing', () async {
      for (final (status, body) in [
        (502, <String, Object?>{'detail': 'bad gateway'}),
        (200, <String, Object?>{'error': 'Frontend not built'}),
        (200, <String, Object?>{'version': '1.0.0'}),
      ]) {
        final heard = <ServerFlavor>[];
        final failing = Dio()
          ..interceptors.add(
            InterceptorsWrapper(
              onRequest: (options, handler) => handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: status,
                  data: body,
                ),
              ),
            ),
          );

        final identity = await ServerVersionService(
          failing,
          onFlavor: heard.add,
        ).identity();

        expect(identity, isNull, reason: '$status $body');
        expect(heard, isEmpty, reason: '$status $body');
      }
    });
  });
}
