import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/core/watch/wear_relay_claim.dart';
import 'package:bambuddy_mobile/core/watch/wear_relay_handler.dart';
import 'package:bambuddy_mobile/core/watch/wear_rpc.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_watch_connectivity.dart';

import '../../helpers.dart';

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late FakeWatchConnectivity watch;

  setUp(() {
    dio = testDio();
    adapter = mockServer(dio);
    watch = FakeWatchConnectivity();
  });

  /// Delivers [request] to the handler and returns its (single) reply.
  Future<WearRpcResponse> roundTrip(
    WearRelayHandler handler,
    WearRpcRequest request,
  ) async {
    await handler.start();
    watch.deliver(request.encode());
    await pumpEventQueue();
    expect(watch.sent, hasLength(1));
    return WearRpcResponse.decode(watch.sent.single)!;
  }

  group('the plate-clear setting beside the fleet', () {
    void fleet({required bool awaiting}) {
      adapter
        ..onGet(
          '/api/v1/printers/',
          (s) => s.reply(200, [
            {'id': 1, 'name': 'X1C'},
          ]),
        )
        ..onGet(
          '/api/v1/printers/1/status',
          (s) => s.reply(200, {'id': 1, 'awaiting_plate_clear': awaiting}),
        );
    }

    Future<Map<String, dynamic>> read() async => (await roundTrip(
      WearRelayHandler(
        watch: watch,
        serverId: () => serverTag(dio.options.baseUrl),
        dio: () => dio,
      ),
      WearRpcRequest.create(WearRpcAction.getFleet),
    )).data!;

    for (final required in [true, false]) {
      test('says $required where a printer waits for its plate', () async {
        fleet(awaiting: true);
        adapter.onGet(
          '/api/v1/settings',
          (s) => s.reply(200, {'require_plate_clear': required}),
        );

        expect((await read())['plateGate'], required);
      });
    }

    test('is left out, not "no", when the settings cannot be read', () async {
      fleet(awaiting: true);
      adapter.onGet(
        '/api/v1/settings',
        (s) => s.reply(500, {'detail': 'boom'}),
      );

      final data = await read();

      expect(data.containsKey('plateGate'), isFalse);
      expect(data['printers'], hasLength(1));
    });

    test('is not asked for while no printer waits', () async {
      fleet(awaiting: false);
      final log = captureRequests(dio);

      expect((await read()).containsKey('plateGate'), isFalse);
      expect([
        for (final r in log.requests) r.path,
      ], isNot(contains('/api/v1/settings')));
    });
  });

  group('the queue', () {
    WearRelayHandler handler() => WearRelayHandler(
      watch: watch,
      serverId: () => serverTag(dio.options.baseUrl),
      dio: () => dio,
    );

    test('a queue command reaches the server', () async {
      adapter.onPost(
        '/api/v1/queue/4/cancel',
        (s) => s.reply(200, {'message': 'ok'}),
      );

      final res = await roundTrip(
        handler(),
        WearRpcRequest.create(
          WearRpcAction.queueWrite,
          args: {'op': 'cancel', 'itemId': 4},
        ),
      );

      expect(res.ok, isTrue, reason: '${res.error}');
    });

    // The action is what the retry rules read, so it must match the op.
    for (final (action, args) in [
      (WearRpcAction.queueWrite, {'op': 'duplicate', 'itemId': 4}),
      (WearRpcAction.queueRead, {'op': 'cancel', 'itemId': 4}),
      (WearRpcAction.queueWrite, {'op': 'unheard-of'}),
      (WearRpcAction.queueWrite, {'op': 'cancel'}),
    ]) {
      test('${action.name} with $args is refused', () async {
        final res = await roundTrip(
          handler(),
          WearRpcRequest.create(action, args: args),
        );

        expect(res.error, 'bad-request');
      });
    }
  });

  group('the smart plug', () {
    WearRelayHandler handler() => WearRelayHandler(
      watch: watch,
      serverId: () => serverTag(dio.options.baseUrl),
      dio: () => dio,
    );

    Future<WearRpcResponse> read() => roundTrip(
      handler(),
      WearRpcRequest.create(WearRpcAction.getPlug, printerId: 1),
    );

    void plugs(List<Map<String, dynamic>> list) =>
        adapter.onGet('/api/v1/smart-plugs/', (s) => s.reply(200, list));

    test('getPlug answers with the printer\'s main plug, raw', () async {
      plugs([
        {'id': 1, 'printer_id': 1, 'controls_printer_power': false},
        {'id': 2, 'printer_id': 1, 'name': 'Outlet', 'extra': 'kept'},
        {'id': 3, 'printer_id': 2},
      ]);
      adapter.onGet(
        '/api/v1/smart-plugs/2/status',
        (s) => s.reply(200, {'state': 'ON'}),
      );

      final res = await read();

      expect(res.data!['plug'], {
        'id': 2,
        'printer_id': 1,
        'name': 'Outlet',
        'extra': 'kept',
      });
      expect(res.data!['status'], {'state': 'ON'});
    });

    test('getPlug of a printer without one is an empty ok', () async {
      plugs([
        {'id': 3, 'printer_id': 2},
      ]);

      final res = await read();

      expect(res.ok, isTrue);
      expect(res.data, isEmpty);
    });

    test('a status that cannot be read leaves the plug', () async {
      plugs([
        {'id': 2, 'printer_id': 1},
      ]);
      adapter.onGet(
        '/api/v1/smart-plugs/2/status',
        (s) => s.reply(500, {'detail': 'boom'}),
      );

      final res = await read();

      expect(res.data!.keys, ['plug']);
    });

    for (final (action, wire) in [
      (WearRpcAction.plugOn, 'on'),
      (WearRpcAction.plugOff, 'off'),
    ]) {
      test('${action.name} switches the named plug', () async {
        adapter.onPost(
          '/api/v1/smart-plugs/9/control',
          (s) => s.reply(200, {'success': true}),
          data: {'action': wire},
        );

        final res = await roundTrip(
          handler(),
          WearRpcRequest.create(action, printerId: 1, plugId: 9),
        );

        expect(res.ok, isTrue, reason: '${res.error}');
      });
    }

    test('a switch without a plug id is a bad request', () async {
      final res = await roundTrip(
        handler(),
        WearRpcRequest.create(WearRpcAction.plugOff, printerId: 1),
      );

      expect(res.error, 'bad-request');
    });
  });

  test('getFleet: raw list + statuses pass through, correlated id', () async {
    adapter
      ..onGet(
        '/api/v1/printers/',
        (s) => s.reply(200, [
          {'id': 1, 'name': 'X1C'},
          {'id': 2, 'name': 'P1S'},
        ]),
      )
      ..onGet(
        '/api/v1/printers/1/status',
        (s) => s.reply(200, {'id': 1, 'state': 'RUNNING'}),
      )
      ..onGet(
        '/api/v1/printers/2/status',
        (s) => s.reply(500, {'detail': 'offline'}),
      );
    final handler = WearRelayHandler(
      watch: watch,
      serverId: () => serverTag(dio.options.baseUrl),
      dio: () => dio,
    );

    final req = WearRpcRequest.create(WearRpcAction.getFleet);
    final res = await roundTrip(handler, req);

    expect(res.id, req.id);
    expect(res.ok, isTrue);
    final printers = res.data!['printers'] as List;
    expect(printers, hasLength(2));
    final first = printers[0] as Map<String, dynamic>;
    expect((first['status'] as Map<String, dynamic>)['state'], 'RUNNING');
    // Failed status fetch drops only that printer's status.
    final second = printers[1] as Map<String, dynamic>;
    expect(second.containsKey('status'), isFalse);
  });

  test(
    'getFleet: queuePending counts only pending items (printing excluded)',
    () async {
      adapter
        ..onGet('/api/v1/printers/', (s) => s.reply(200, <dynamic>[]))
        ..onGet(
          '/api/v1/queue/',
          (s) => s.reply(200, [
            {'id': 1, 'position': 1, 'status': 'pending'},
            {'id': 2, 'position': 2, 'status': 'printing'},
            {'id': 3, 'position': 3, 'status': 'completed'},
            {'id': 4, 'position': 4, 'status': 'pending'},
          ]),
        );
      final handler = WearRelayHandler(
        watch: watch,
        serverId: () => serverTag(dio.options.baseUrl),
        dio: () => dio,
      );

      final res = await roundTrip(
        handler,
        WearRpcRequest.create(WearRpcAction.getFleet),
      );

      expect(res.data!['queuePending'], 2);
    },
  );

  test(
    'getFleet: asks the server for pending only, not the whole history',
    () async {
      // Unfiltered, this endpoint answers with every print ever queued — 218 kB
      // on a real server — for a number the watch renders as one digit. The mock
      // matches only the filtered request, so dropping the filter fails here.
      adapter
        ..onGet('/api/v1/printers/', (s) => s.reply(200, <dynamic>[]))
        ..onGet(
          '/api/v1/queue/',
          (s) => s.reply(200, [
            {'id': 1, 'position': 1, 'status': 'pending'},
          ]),
          queryParameters: {'status': 'pending'},
        );
      final handler = WearRelayHandler(
        watch: watch,
        serverId: () => serverTag(dio.options.baseUrl),
        dio: () => dio,
      );

      final res = await roundTrip(
        handler,
        WearRpcRequest.create(WearRpcAction.getFleet),
      );

      expect(res.data!['queuePending'], 1);
    },
  );

  test(
    'getFleet: failed queue fetch omits queuePending (unknown, not zero)',
    () async {
      adapter.onGet('/api/v1/printers/', (s) => s.reply(200, <dynamic>[]));
      // /api/v1/queue/ is unmocked → the fetch fails → key absent.
      final handler = WearRelayHandler(
        watch: watch,
        serverId: () => serverTag(dio.options.baseUrl),
        dio: () => dio,
      );

      final res = await roundTrip(
        handler,
        WearRpcRequest.create(WearRpcAction.getFleet),
      );

      expect(res.ok, isTrue);
      expect(res.data!.containsKey('queuePending'), isFalse);
    },
  );

  test(
    'getFleet: liveStatus cache short-circuits the REST status fetch',
    () async {
      // Only the list route is mocked — a REST status fetch would 404 and the
      // status would be dropped, so a present status proves the cache was used.
      adapter.onGet(
        '/api/v1/printers/',
        (s) => s.reply(200, [
          {'id': 7, 'name': 'X1C'},
        ]),
      );
      final handler = WearRelayHandler(
        watch: watch,
        serverId: () => serverTag(dio.options.baseUrl),
        dio: () => dio,
        liveStatus: (id) => id == 7 ? {'id': 7, 'state': 'PAUSE'} : null,
      );

      final res = await roundTrip(
        handler,
        WearRpcRequest.create(WearRpcAction.getFleet),
      );

      final printer =
          (res.data!['printers'] as List).single as Map<String, dynamic>;
      expect((printer['status'] as Map<String, dynamic>)['state'], 'PAUSE');
    },
  );

  test('clear-plate lowers the gate in the cache the watch reads back', () async {
    // The printer this happens on is off (Auto Power Off), so the server has no
    // MQTT client for it and pushes no frame when the gate goes down. Without
    // this the watch's own refresh right after the tap would read the stale
    // `true` back out of the cache and draw the button again — and the second
    // tap gets a 400.
    adapter
      ..onPost(
        '/api/v1/printers/7/clear-plate',
        (s) => s.reply(200, {'ok': true}),
      )
      ..onGet(
        '/api/v1/printers/',
        (s) => s.reply(200, [
          {'id': 7, 'name': 'X1C'},
        ]),
      );
    final cached = <int, Map<String, dynamic>>{
      7: {'id': 7, 'connected': false, 'awaiting_plate_clear': true},
    };
    final handler = WearRelayHandler(
      watch: watch,
      serverId: () => serverTag(dio.options.baseUrl),
      dio: () => dio,
      liveStatus: (id) => cached[id],
      plateGateAcknowledged: (id) =>
          cached[id]?['awaiting_plate_clear'] = false,
    );

    final ack = await roundTrip(
      handler,
      WearRpcRequest.create(WearRpcAction.clearPlate, printerId: 7),
    );
    expect(ack.ok, isTrue);

    watch.sent.clear();
    final fleet = await roundTrip(
      handler,
      WearRpcRequest.create(WearRpcAction.getFleet),
    );
    final printer =
        (fleet.data!['printers'] as List).single as Map<String, dynamic>;
    expect(
      (printer['status'] as Map<String, dynamic>)['awaiting_plate_clear'],
      isFalse,
    );
  });

  test('command executes the POST and replies ok', () async {
    adapter.onPost(
      '/api/v1/printers/3/print/pause',
      (s) => s.reply(200, {'ok': true}),
    );
    final handler = WearRelayHandler(
      watch: watch,
      serverId: () => serverTag(dio.options.baseUrl),
      dio: () => dio,
    );

    final res = await roundTrip(
      handler,
      WearRpcRequest.create(WearRpcAction.pause, printerId: 3),
    );

    expect(res.ok, isTrue);
  });

  test('getServerVersion: the server\'s own string, verbatim', () async {
    adapter.onGet(
      '/api/v1/updates/version',
      (s) => s.reply(200, {'version': '1.2.6b1', 'repo': 'maziggy/bambuddy'}),
    );
    final handler = WearRelayHandler(
      watch: watch,
      serverId: () => serverTag(dio.options.baseUrl),
      dio: () => dio,
    );

    final res = await roundTrip(
      handler,
      WearRpcRequest.create(WearRpcAction.getServerVersion),
    );

    expect(res.ok, isTrue);
    expect(res.data!['version'], '1.2.6b1');
  });

  test(
    'getServerVersion: a Printbuddy is named, in the same one string',
    () async {
      // The reply shape is the one every watch build already decodes (`version`,
      // a string, wearRpcVersion 2): only the text grows, and it is display only.
      adapter.onGet(
        '/api/v1/updates/version',
        (s) => s.reply(200, {
          'version': '0.2.5.7b1',
          'display_version': '0.2.5.7b1 (6df5941)',
          'repo': 'vmhomelab/Printbuddy',
        }),
      );
      final handler = WearRelayHandler(
        watch: watch,
        serverId: () => serverTag(dio.options.baseUrl),
        dio: () => dio,
      );

      final res = await roundTrip(
        handler,
        WearRpcRequest.create(WearRpcAction.getServerVersion),
      );

      expect(res.ok, isTrue);
      expect(res.data!.keys, ['version']);
      expect(res.data!['version'], 'Printbuddy 0.2.5.7b1 (6df5941)');
    },
  );

  test('getServerVersion: a server without the route answers empty', () async {
    // An older bambuddy is not a failed request — the watch is told "nobody
    // knows", which is a footer line, not an error.
    adapter.onGet('/api/v1/updates/version', (s) => s.reply(404, null));
    final handler = WearRelayHandler(
      watch: watch,
      serverId: () => serverTag(dio.options.baseUrl),
      dio: () => dio,
    );

    final res = await roundTrip(
      handler,
      WearRpcRequest.create(WearRpcAction.getServerVersion),
    );

    expect(res.ok, isTrue);
    expect(res.data?['version'], isNull);
  });

  test('getServerVersion: asked twice, the server is read once', () async {
    // The watch polls; the version does not move without a restart that drops
    // the connection anyway, so a cached service is the point of holding one.
    var reads = 0;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          reads++;
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {'version': '1.2.6', 'repo': 'maziggy/bambuddy'},
            ),
          );
        },
      ),
    );
    final handler = WearRelayHandler(
      watch: watch,
      serverId: () => serverTag(dio.options.baseUrl),
      dio: () => dio,
    );
    await handler.start();

    for (var i = 0; i < 2; i++) {
      watch.deliver(
        WearRpcRequest.create(WearRpcAction.getServerVersion).encode(),
      );
      await pumpEventQueue();
    }

    expect(watch.sent, hasLength(2));
    expect(reads, 1);
  });

  test(
    'getServerVersion: a server switch is not answered from the old one',
    () async {
      // The provider hands the handler a *callback*, and deliberately reads
      // rather than watches the profile so a server change does not tear the
      // listener down — which means the client under it is swapped while this
      // object lives. Caching the service without checking that would keep
      // answering with the version of a server the phone left.
      final other = testDio();
      mockServer(other).onGet(
        '/api/v1/updates/version',
        (s) => s.reply(200, {'version': '0.2.4.9', 'repo': 'maziggy/bambuddy'}),
      );
      adapter.onGet(
        '/api/v1/updates/version',
        (s) => s.reply(200, {'version': '1.2.6', 'repo': 'maziggy/bambuddy'}),
      );
      var current = dio;
      final handler = WearRelayHandler(
        watch: watch,
        serverId: () => serverTag(dio.options.baseUrl),
        dio: () => current,
      );
      await handler.start();

      watch.deliver(
        WearRpcRequest.create(WearRpcAction.getServerVersion).encode(),
      );
      await pumpEventQueue();
      current = other;
      watch.deliver(
        WearRpcRequest.create(WearRpcAction.getServerVersion).encode(),
      );
      await pumpEventQueue();

      final answers = [
        for (final sent in watch.sent)
          WearRpcResponse.decode(sent)!.data?['version'],
      ];
      expect(answers, ['1.2.6', '0.2.4.9']);
    },
  );

  test('a request names the server by its id, whatever its address', () async {
    adapter.onGet('/api/v1/printers/', (s) => s.reply(200, <Object>[]));
    final handler = WearRelayHandler(
      watch: watch,
      serverId: () => 'one',
      dio: () => dio,
    );

    Future<WearRpcResponse> ask(String server) => roundTrip(
      handler,
      WearRpcRequest.create(WearRpcAction.getFleet, server: server),
    );

    expect((await ask('one')).ok, isTrue);
    watch.sent.clear();
    expect((await ask(serverTag(dio.options.baseUrl))).error, 'other-server');
  });

  group('a watch on another server than the phone', () {
    for (final action in [WearRpcAction.getFleet, WearRpcAction.stop]) {
      test('${action.name} is refused, and the server hears nothing', () async {
        var asked = 0;
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              asked++;
              handler.next(options);
            },
          ),
        );
        final handler = WearRelayHandler(
          watch: watch,
          serverId: () => serverTag(dio.options.baseUrl),
          dio: () => dio,
        );

        final res = await roundTrip(
          handler,
          WearRpcRequest.create(
            action,
            printerId: 3,
            server: serverTag('http://elsewhere:8000'),
          ),
        );

        expect(res.ok, isFalse);
        expect(res.error, 'other-server');
        expect(asked, 0);
      });
    }

    test('the phone\'s own server is answered', () async {
      adapter.onPost(
        '/api/v1/printers/3/print/stop',
        (s) => s.reply(200, {'ok': true}),
      );
      final handler = WearRelayHandler(
        watch: watch,
        serverId: () => serverTag(dio.options.baseUrl),
        dio: () => dio,
      );

      final res = await roundTrip(
        handler,
        WearRpcRequest.create(
          WearRpcAction.stop,
          printerId: 3,
          server: serverTag(dio.options.baseUrl),
        ),
      );

      expect(res.ok, isTrue);
    });
  });

  test('no profile → phone-unconfigured', () async {
    final handler = WearRelayHandler(
      watch: watch,
      serverId: () => serverTag(dio.options.baseUrl),
      dio: () => null,
    );

    final res = await roundTrip(
      handler,
      WearRpcRequest.create(WearRpcAction.getFleet),
    );

    expect(res.ok, isFalse);
    expect(res.error, 'phone-unconfigured');
  });

  test('command without printerId → bad-request', () async {
    final handler = WearRelayHandler(
      watch: watch,
      serverId: () => serverTag(dio.options.baseUrl),
      dio: () => dio,
    );

    final res = await roundTrip(
      handler,
      WearRpcRequest.create(WearRpcAction.stop),
    );

    expect(res.ok, isFalse);
    expect(res.error, 'bad-request');
  });

  test('server 403 → short error code, not a crash', () async {
    adapter.onPost(
      '/api/v1/printers/3/print/stop',
      (s) => s.reply(403, {'detail': 'no'}),
    );
    final handler = WearRelayHandler(
      watch: watch,
      serverId: () => serverTag(dio.options.baseUrl),
      dio: () => dio,
    );

    final res = await roundTrip(
      handler,
      WearRpcRequest.create(WearRpcAction.stop, printerId: 3),
    );

    expect(res.ok, isFalse);
    expect(res.error, 'forbidden');
  });

  test('startNext on empty queue → empty-queue', () async {
    adapter.onGet('/api/v1/queue/', (s) => s.reply(200, <dynamic>[]));
    final handler = WearRelayHandler(
      watch: watch,
      serverId: () => serverTag(dio.options.baseUrl),
      dio: () => dio,
    );

    final res = await roundTrip(
      handler,
      WearRpcRequest.create(WearRpcAction.startNext, printerId: 1),
    );

    expect(res.ok, isFalse);
    expect(res.error, 'empty-queue');
  });

  test('any other StateError is a phone-error, not a code', () async {
    // Only `empty-queue` is an outcome; a stray "Bad state" message used to
    // reach the watch as if it were one. And it is a bug, so it is reported
    // with its stack rather than swallowed.
    final reported = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = reported.add;
    addTearDown(() => FlutterError.onError = previous);
    final handler = WearRelayHandler(
      watch: watch,
      serverId: () => serverTag(dio.options.baseUrl),
      dio: () => throw StateError('No element'),
    );

    final res = await roundTrip(
      handler,
      WearRpcRequest.create(WearRpcAction.pause, printerId: 1),
    );

    expect(res.ok, isFalse);
    expect(res.error, 'phone-error');
    expect(reported.single.exception, isA<StateError>());
    expect(reported.single.stack, isNotNull);
  });

  test('hmsAction relays the fault verbatim to the server', () async {
    adapter.onPost(
      '/api/v1/printers/3/hms/execute-action',
      (s) => s.reply(200, {'success': true}),
      data: Matchers.any,
    );
    final sent = captureRequests(dio);
    final handler = WearRelayHandler(
      watch: watch,
      serverId: () => serverTag(dio.options.baseUrl),
      dio: () => dio,
    );

    final res = await roundTrip(
      handler,
      WearRpcRequest.create(
        WearRpcAction.hmsAction,
        printerId: 3,
        printError: '03008004',
        hmsAction: 'RESUME_PRINTING',
        jobId: '746795586',
      ),
    );

    expect(res.ok, isTrue);
    // The firmware matches on this code; a phone that rewrote it would have the
    // printer drop the command without a word.
    expect(sent.calls, ['POST /api/v1/printers/3/hms/execute-action']);
    expect(sent.last.data, {
      'print_error': '03008004',
      'action': 'RESUME_PRINTING',
      'job_id': '746795586',
    });
  });

  test('hmsClear needs nothing but the printer', () async {
    adapter.onPost(
      '/api/v1/printers/3/hms/clear',
      (s) => s.reply(200, {'success': true}),
    );
    final handler = WearRelayHandler(
      watch: watch,
      serverId: () => serverTag(dio.options.baseUrl),
      dio: () => dio,
    );

    final res = await roundTrip(
      handler,
      WearRpcRequest.create(WearRpcAction.hmsClear, printerId: 3),
    );

    expect(res.ok, isTrue);
  });

  test('hmsAction without a code or action → bad-request, no call', () async {
    final handler = WearRelayHandler(
      watch: watch,
      serverId: () => serverTag(dio.options.baseUrl),
      dio: () => dio,
    );

    final res = await roundTrip(
      handler,
      WearRpcRequest.create(WearRpcAction.hmsAction, printerId: 3),
    );

    expect(res.ok, isFalse);
    expect(res.error, 'bad-request');
  });

  test(
    'the printer not answering an action surfaces as its own code',
    () async {
      // The route waits 2.5s for the printer and 502s when it stays silent —
      // "the command went out and nothing came back", which the watch words
      // differently from a refusal.
      adapter.onPost(
        '/api/v1/printers/3/hms/execute-action',
        (s) =>
            s.reply(502, {'detail': 'Printer did not acknowledge HMS action'}),
        data: Matchers.any,
      );
      final handler = WearRelayHandler(
        watch: watch,
        serverId: () => serverTag(dio.options.baseUrl),
        dio: () => dio,
      );

      final res = await roundTrip(
        handler,
        WearRpcRequest.create(
          WearRpcAction.hmsAction,
          printerId: 3,
          printError: '03008004',
          hmsAction: 'RESUME_PRINTING',
        ),
      );

      expect(res.ok, isFalse);
      expect(res.error, 'badResponse');
    },
  );

  test(
    'ignores non-request messages (no reply loop on own responses)',
    () async {
      await WearRelayHandler(
        watch: watch,
        serverId: () => serverTag(dio.options.baseUrl),
        dio: () => dio,
      ).start();
      watch.deliver(const WearRpcResponse.ok('x').encode());
      await pumpEventQueue();
      expect(watch.sent, isEmpty);
    },
  );

  group('the claim', () {
    late SettingsRepository settings;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      settings = SettingsRepository(await SharedPreferences.getInstance());
    });

    WearRelayHandler handlerWithClaim({String nonce = 'ui'}) =>
        WearRelayHandler(
          watch: watch,
          serverId: () => serverTag(dio.options.baseUrl),
          dio: () => dio,
          // One process, because that is the case the nonce exists for: the
          // foreground service's isolate shares the app's.
          claim: WearRelayClaim(settings, processId: 4242, nonce: nonce),
        );

    test('taken while listening, released when it stops', () async {
      // The native listener service reads this to decide whether to wake an
      // engine of its own; a listener without a claim would be answered twice.
      final handler = handlerWithClaim();
      await handler.start();
      expect(settings.loadWearRelayClaim(), '4242:ui');

      await handler.stop();
      expect(settings.loadWearRelayClaim(), isNull);
    });

    test(
      'the hand-over inside one process survives the outgoing release',
      () async {
        // Backgrounding starts the service's isolate and stops the app's
        // handler, both without waiting for the other. They share a pid, so only
        // the nonce keeps the leaving one from wiping the arriving one's claim —
        // and an unclaimed listener is answered by a woken engine as well.
        final leaving = handlerWithClaim();
        await leaving.start();
        await WearRelayClaim(settings, processId: 4242, nonce: 'fgs').take();

        await leaving.stop();

        expect(settings.loadWearRelayClaim(), '4242:fgs');
      },
    );

    test('a claim another process has taken over is left alone', () async {
      final handler = handlerWithClaim();
      await handler.start();
      // The app was killed and restarted while this handler was shutting down.
      await settings.saveWearRelayClaim('99:other');

      await handler.stop();
      expect(settings.loadWearRelayClaim(), '99:other');
    });

    test('a start that arrives mid-stop still ends up listening', () async {
      // Pause then resume in quick succession. Read against a half-cancelled
      // subscription, `start` used to return believing it had nothing to do —
      // leaving no listener and no claim, and the phone answering nothing.
      final handler = handlerWithClaim();
      await handler.start();
      adapter.onPost(
        '/api/v1/printers/1/print/pause',
        (s) => s.reply(200, {'ok': true}),
      );

      final stopping = handler.stop();
      final starting = handler.start();
      await Future.wait([stopping, starting]);

      expect(settings.loadWearRelayClaim(), '4242:ui');
      watch.deliver(
        WearRpcRequest.create(WearRpcAction.pause, printerId: 1).encode(),
      );
      await pumpEventQueue();
      expect(watch.sent, hasLength(1));
    });

    test(
      'handlers without one still answer (nothing native to coordinate)',
      () async {
        adapter.onPost(
          '/api/v1/printers/1/print/pause',
          (s) => s.reply(200, {'ok': true}),
        );
        final handler = WearRelayHandler(
          watch: watch,
          serverId: () => serverTag(dio.options.baseUrl),
          dio: () => dio,
        );
        await handler.start();
        watch.deliver(
          WearRpcRequest.create(WearRpcAction.pause, printerId: 1).encode(),
        );
        await pumpEventQueue();
        expect(settings.loadWearRelayClaim(), isNull);
        expect(WearRpcResponse.decode(watch.sent.single)!.ok, isTrue);
      },
    );
  });
}
