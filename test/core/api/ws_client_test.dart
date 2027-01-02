import 'dart:async';
import 'package:app_util/app_util.dart';
import 'dart:convert';
import 'dart:io' show WebSocketException;

import 'package:bambuddy_mobile/core/api/ws_client.dart';
import 'package:bambuddy_mobile/core/api/ws_messages.dart';
import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:bambuddy_mobile/core/diagnostics/ws_probe.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

/// Mirrors what `dart:io`'s `WebSocket.connect` actually throws when the
/// server responds but doesn't upgrade — the real anchor `_defaultIsAuthError`
/// keys off (`WebSocketException.httpStatusCode`), not a substring match.
WebSocketException _rejected(int httpStatusCode) =>
    WebSocketException('not upgraded to websocket', httpStatusCode);

/// A controllable fake connection: tests manually close the handshake, push
/// frames and simulate the server closing it.
class FakeConn implements WsConnection {
  final _ready = Completer<void>();
  final _frames = StreamController<dynamic>();
  final List<String> sent = [];
  bool closed = false;

  @override
  int? closeCode;
  @override
  String? closeReason;

  void connectOk() => _ready.complete();
  void connectFail([Object e = 'handshake failed']) => _ready.completeError(e);
  void push(String data) => _frames.add(data);
  void serverClose({int? code, String? reason}) {
    closeCode = code;
    closeReason = reason;
    if (!_frames.isClosed) _frames.close();
  }

  @override
  Future<void> get ready => _ready.future;
  @override
  Stream<dynamic> get stream => _frames.stream;
  @override
  void send(String data) => sent.add(data);
  @override
  Future<void> close() async {
    closed = true;
    if (!_frames.isClosed) await _frames.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Builds the client + a list of created connections (one per attempt).
  ({WsClient client, List<FakeConn> conns}) build({
    JitterBackoff? backoff,
    Future<bool> Function()? refreshAuth,
    Future<String?> Function()? queryToken,
  }) {
    final conns = <FakeConn>[];
    final client = WsClient(
      url: Uri.parse('wss://example/api/v1/ws'),
      authHeaders: () async => const {'X-API-Key': 'k'},
      connect: (_, _) {
        final c = FakeConn();
        conns.add(c);
        return c;
      },
      backoff: backoff ?? JitterBackoff(random: () => 1.0),
      refreshAuth: refreshAuth,
      queryToken: queryToken,
    );
    return (client: client, conns: conns);
  }

  test('a handshake nobody answers is given up and tried again', () {
    fakeAsync((async) {
      final (:client, :conns) = build();
      client.start();
      async.flushMicrotasks();
      expect(conns, hasLength(1));

      // The peer took the connection and never said a word.
      async.elapse(const Duration(minutes: 1));

      expect(conns.first.closed, isTrue);
      expect(conns.length, greaterThan(1));

      client.dispose();
      async.flushMicrotasks();
    });
  });

  group('moving to the other address', () {
    final home = Uri.parse('ws://10.0.0.2/api/v1/ws');

    ({WsClient client, List<(Uri, FakeConn)> conns}) moving({
      void Function(WsClient client, Uri url)? onUnreachable,
      Future<String?> Function()? queryToken,
    }) {
      final conns = <(Uri, FakeConn)>[];
      late final WsClient client;
      client = WsClient(
        url: Uri.parse('wss://example/api/v1/ws'),
        authHeaders: () async => const {},
        connect: (url, _) {
          final conn = FakeConn();
          conns.add((url, conn));
          return conn;
        },
        backoff: JitterBackoff(random: () => 1.0),
        queryToken: queryToken,
        onUnreachable: (url) => onUnreachable?.call(client, url),
      );
      addTearDown(client.dispose);
      return (client: client, conns: conns);
    }

    test('closes the socket and opens one there, once', () {
      fakeAsync((async) {
        final (:client, :conns) = moving();
        client.start();
        async.flushMicrotasks();
        conns.single.$2.connectOk();
        async.flushMicrotasks();

        client
          ..moveTo(home)
          ..moveTo(home);
        async.elapse(const Duration(seconds: 1));

        expect(conns.first.$2.closed, isTrue);
        expect(conns.skip(1).single.$1, home);
      });
    });

    test('ends a wait for the next attempt', () {
      fakeAsync((async) {
        final (:client, :conns) = moving();
        client.start();
        async.flushMicrotasks();
        conns.single.$2.connectFail();
        async.flushMicrotasks();
        expect(client.state, WsConnectionState.waitingRetry);

        client.moveTo(home);
        async.flushMicrotasks();
        expect(conns.last.$1, home);
        conns.last.$2.connectOk();
        async.elapse(const Duration(minutes: 1));
        expect(conns, hasLength(2), reason: 'the old wait is over');
      });
    });

    test('in the background is only remembered', () {
      fakeAsync((async) {
        final (:client, :conns) = moving();
        client
          ..start()
          ..suspend()
          ..moveTo(home);
        async.flushMicrotasks();
        expect(conns, isEmpty);
        client.resume();
        async.flushMicrotasks();
        expect(conns.single.$1, home);
      });
    });

    test('an address that gives no answer is told, without the token, and a '
        'move made there replaces the attempt', () {
      fakeAsync((async) {
        final told = <Uri>[];
        final (:client, :conns) = moving(
          queryToken: () async => 'secret',
          onUnreachable: (client, url) {
            told.add(url);
            client.moveTo(home);
          },
        );
        client.start();
        async.flushMicrotasks();
        conns.single.$2.connectFail();
        async.flushMicrotasks();

        expect(told, [Uri.parse('wss://example/api/v1/ws')]);
        expect(client.state, WsConnectionState.connecting);
        conns.last.$2.connectOk();
        async.elapse(const Duration(minutes: 1));
        expect(conns, hasLength(2));
      });
    });

    test('a refusal is an answer', () {
      fakeAsync((async) {
        final told = <Uri>[];
        final (:client, :conns) = moving(
          onUnreachable: (_, url) => told.add(url),
        );
        client.start();
        async.flushMicrotasks();
        conns.single.$2.connectFail(_rejected(403));
        async.flushMicrotasks();
        expect(told, isEmpty);
      });
    });
  });

  test('going to the background ends a handshake still under way', () {
    fakeAsync((async) {
      final (:client, :conns) = build();
      client.start();
      async.flushMicrotasks();

      client.suspend();
      async.flushMicrotasks();
      expect(conns.single.closed, isTrue);

      // What closing it does to the handshake is not a failure to retry.
      conns.single.connectFail();
      async.elapse(const Duration(minutes: 2));
      expect(conns, hasLength(1));

      client.dispose();
      async.flushMicrotasks();
    });
  });

  test('an inventory frame reaches the stream that re-reads the shelf', () {
    fakeAsync((async) {
      final (:client, :conns) = build();
      var heard = 0;
      client.inventoryChanges.listen((_) => heard++);

      client.start();
      async.flushMicrotasks();
      conns[0].connectOk();
      async.flushMicrotasks();

      conns[0].push('{"type":"inventory_changed"}');
      conns[0].push('{"type":"spool_assignment_changed","printer_id":1}');
      async.flushMicrotasks();

      expect(heard, 2);

      client.dispose();
      async.flushMicrotasks();
    });
  });

  test('both billing frames reach the stream of billing alerts', () {
    fakeAsync((async) {
      final (:client, :conns) = build();
      final heard = <BillingAlertKind>[];
      client.billingAlerts.listen((a) => heard.add(a.kind));

      client.start();
      async.flushMicrotasks();
      conns[0].connectOk();
      async.flushMicrotasks();

      conns[0].push('{"type":"kill_switch_triggered","printer_id":2}');
      conns[0].push('{"type":"billing_charge_failed","printer_id":2}');
      conns[0].push('{"type":"billing_charge_failed"}');
      async.flushMicrotasks();

      expect(heard, [
        BillingAlertKind.killSwitch,
        BillingAlertKind.chargeFailed,
      ]);

      client.dispose();
      async.flushMicrotasks();
    });
  });

  test('an announcements frame reaches its own stream', () {
    fakeAsync((async) {
      final (:client, :conns) = build();
      var heard = 0;
      client.announcementChanges.listen((_) => heard++);

      client.start();
      async.flushMicrotasks();
      conns[0].connectOk();
      async.flushMicrotasks();

      conns[0].push('{"type":"announcements_changed"}');
      async.flushMicrotasks();

      expect(heard, 1);

      client.dispose();
      async.flushMicrotasks();
    });
  });

  test(
    'happy path: connecting → connected, frame → status, ping after 25s',
    () {
      fakeAsync((async) {
        final (:client, :conns) = build();
        final statuses = [];
        client.statuses.listen(statuses.add);

        client.start();
        async.flushMicrotasks();
        expect(conns, hasLength(1));
        expect(client.state, WsConnectionState.connecting);

        conns[0].connectOk();
        async.flushMicrotasks();
        expect(client.state, WsConnectionState.connected);

        conns[0].push(readFixtureString('ws_printer_status.json'));
        async.flushMicrotasks();
        expect(statuses, hasLength(1));
        expect(statuses.first.id, 1);
        expect(statuses.first.name, 'X2D-3DP');

        async.elapse(const Duration(seconds: 25));
        expect(conns[0].sent, contains('{"type":"ping"}'));

        client.dispose();
        async.flushMicrotasks();
      });
    },
  );

  test('closed by server → waitingRetry → reconnect after backoff', () {
    fakeAsync((async) {
      final (:client, :conns) = build();
      client.start();
      async.flushMicrotasks();
      conns[0].connectOk();
      async.flushMicrotasks();
      expect(client.state, WsConnectionState.connected);

      conns[0].serverClose();
      async.flushMicrotasks();
      expect(client.state, WsConnectionState.waitingRetry);
      expect(conns, hasLength(1)); // hasn't resumed yet

      // Connection was alive <30s → backoff not reset; attempt 0, rand=1 → 1s.
      async.elapse(const Duration(seconds: 1));
      async.flushMicrotasks();
      expect(conns, hasLength(2));
      expect(client.state, WsConnectionState.connecting);

      client.dispose();
      async.flushMicrotasks();
    });
  });

  test('silence > idleTimeout: watchdog forces reconnect', () {
    fakeAsync((async) {
      final (:client, :conns) = build();
      client.start();
      async.flushMicrotasks();
      conns[0].connectOk();
      async.flushMicrotasks();

      // No frame for 60s → watchdog. Pings along the way (25s, 50s).
      async.elapse(const Duration(seconds: 60));
      async.flushMicrotasks();
      expect(client.state, WsConnectionState.waitingRetry);
      expect(conns[0].sent.length, greaterThanOrEqualTo(2));

      client.dispose();
      async.flushMicrotasks();
    });
  });

  test('failed handshake → waitingRetry → next attempt', () {
    fakeAsync((async) {
      final (:client, :conns) = build();
      client.start();
      async.flushMicrotasks();
      conns[0].connectFail(_rejected(401));
      async.flushMicrotasks();
      expect(client.state, WsConnectionState.waitingRetry);

      async.elapse(const Duration(seconds: 1));
      async.flushMicrotasks();
      expect(conns, hasLength(2));

      client.dispose();
      async.flushMicrotasks();
    });
  });

  test('suspend closes the socket without reconnect; resume resumes', () {
    fakeAsync((async) {
      final (:client, :conns) = build();
      client.start();
      async.flushMicrotasks();
      conns[0].connectOk();
      async.flushMicrotasks();
      expect(client.state, WsConnectionState.connected);

      client.suspend();
      expect(client.state, WsConnectionState.suspended);
      expect(conns[0].closed, isTrue);

      // No attempts in the background, even after a long time.
      async.elapse(const Duration(minutes: 5));
      async.flushMicrotasks();
      expect(conns, hasLength(1));

      client.resume();
      async.flushMicrotasks();
      expect(conns, hasLength(2));
      expect(client.state, WsConnectionState.connecting);
      conns[1].connectOk();
      async.flushMicrotasks();
      expect(client.state, WsConnectionState.connected);

      client.dispose();
      async.flushMicrotasks();
    });
  });

  group('JWT re-login on a rejected handshake', () {
    test('auth rejection + successful re-login → immediate reconnect', () {
      fakeAsync((async) {
        var refreshCalls = 0;
        final (:client, :conns) = build(
          refreshAuth: () async {
            refreshCalls++;
            return true;
          },
        );
        client.start();
        async.flushMicrotasks();

        conns[0].connectFail(_rejected(401));
        async.flushMicrotasks();

        expect(refreshCalls, 1);
        // After a successful re-login it connects RIGHT AWAY, without waiting for backoff.
        expect(conns, hasLength(2));
        expect(client.state, WsConnectionState.connecting);

        conns[1].connectOk();
        async.flushMicrotasks();
        expect(client.state, WsConnectionState.connected);

        client.dispose();
        async.flushMicrotasks();
      });
    });

    test('auth rejection + failed re-login → regular backoff', () {
      fakeAsync((async) {
        var refreshCalls = 0;
        final (:client, :conns) = build(
          refreshAuth: () async {
            refreshCalls++;
            return false;
          },
        );
        client.start();
        async.flushMicrotasks();

        conns[0].connectFail(_rejected(401));
        async.flushMicrotasks();

        expect(refreshCalls, 1);
        expect(client.state, WsConnectionState.waitingRetry);
        expect(
          conns,
          hasLength(1),
        ); // waits for backoff, doesn't connect right away

        async.elapse(const Duration(seconds: 1));
        async.flushMicrotasks();
        expect(conns, hasLength(2));

        client.dispose();
        async.flushMicrotasks();
      });
    });

    test('a re-login that throws backs off and may log in again', () {
      fakeAsync((async) {
        var refreshCalls = 0;
        final (:client, :conns) = build(
          refreshAuth: () async {
            refreshCalls++;
            throw StateError('keystore');
          },
        );
        client.start();
        async.flushMicrotasks();

        conns[0].connectFail(_rejected(401));
        async.flushMicrotasks();
        expect(client.state, WsConnectionState.waitingRetry);

        async.elapse(const Duration(seconds: 1));
        async.flushMicrotasks();
        expect(conns, hasLength(2));

        // A throw is not a refusal, so the next rejection tries again.
        conns[1].connectFail(_rejected(401));
        async.flushMicrotasks();
        expect(refreshCalls, 2);

        client.dispose();
        async.flushMicrotasks();
      });
    });

    test('a non-auth error (no connectivity) does not trigger re-login', () {
      fakeAsync((async) {
        var refreshCalls = 0;
        final (:client, :conns) = build(
          refreshAuth: () async {
            refreshCalls++;
            return true;
          },
        );
        client.start();
        async.flushMicrotasks();

        conns[0].connectFail('SocketException: Connection refused');
        async.flushMicrotasks();

        expect(refreshCalls, 0);
        expect(client.state, WsConnectionState.waitingRetry);

        client.dispose();
        async.flushMicrotasks();
      });
    });

    test(
      'a port containing "403" in a connectivity error does not trigger re-login',
      () {
        // Regression: a server on port 8403 makes a regular SocketException
        // (the address in the message) contain the substring "403" — the
        // classifier MUST look at the type/code, not a bare `toString()` substring.
        fakeAsync((async) {
          var refreshCalls = 0;
          final (:client, :conns) = build(
            refreshAuth: () async {
              refreshCalls++;
              return true;
            },
          );
          client.start();
          async.flushMicrotasks();

          conns[0].connectFail(
            'SocketException: Connection refused (host:8403)',
          );
          async.flushMicrotasks();

          expect(refreshCalls, 0);
          expect(client.state, WsConnectionState.waitingRetry);

          client.dispose();
          async.flushMicrotasks();
        });
      },
    );

    test('re-login happens at most once per failure streak', () {
      fakeAsync((async) {
        var refreshCalls = 0;
        final (:client, :conns) = build(
          refreshAuth: () async {
            refreshCalls++;
            return true; // "refreshed", but the server keeps rejecting anyway
          },
        );
        client.start();
        async.flushMicrotasks();

        conns[0].connectFail(_rejected(401));
        async.flushMicrotasks();
        expect(refreshCalls, 1);
        expect(conns, hasLength(2)); // re-login → reconnect

        // Second attempt also rejected — re-login does NOT repeat (guard).
        conns[1].connectFail(_rejected(401));
        async.flushMicrotasks();
        expect(refreshCalls, 1);
        expect(client.state, WsConnectionState.waitingRetry);

        client.dispose();
        async.flushMicrotasks();
      });
    });
  });

  group('query token (?token=) on handshake', () {
    test('appends the minted token to the connection URL', () {
      fakeAsync((async) {
        final urls = <Uri>[];
        final client = WsClient(
          url: Uri.parse('wss://example/api/v1/ws'),
          authHeaders: () async => const {},
          queryToken: () async => 'tok123',
          connect: (url, _) {
            urls.add(url);
            return FakeConn()..connectOk();
          },
        );
        client.start();
        async.flushMicrotasks();

        expect(urls, hasLength(1));
        expect(urls.first.queryParameters['token'], 'tok123');

        client.dispose();
        async.flushMicrotasks();
      });
    });

    test('token null → URL without the parameter (header-only fallback)', () {
      fakeAsync((async) {
        final urls = <Uri>[];
        final client = WsClient(
          url: Uri.parse('wss://example/api/v1/ws'),
          authHeaders: () async => const {},
          queryToken: () async => null,
          connect: (url, _) {
            urls.add(url);
            return FakeConn()..connectOk();
          },
        );
        client.start();
        async.flushMicrotasks();

        expect(urls.first.queryParameters.containsKey('token'), isFalse);

        client.dispose();
        async.flushMicrotasks();
      });
    });

    test('a token mint error (thrown, not null) → backoff and retry, '
        'NOT header-only fallback', () {
      // WsTokenService.token() returns null ONLY on 404 (old server);
      // a thrown exception is a transient mint failure (5xx/network) — it must
      // not be flattened to a header-only connection (on a server requiring
      // ?token= such a connection would get 401 anyway).
      fakeAsync((async) {
        var mintCalls = 0;
        final urls = <Uri>[];
        final client = WsClient(
          url: Uri.parse('wss://example/api/v1/ws'),
          authHeaders: () async => const {},
          queryToken: () async {
            mintCalls++;
            if (mintCalls == 1) throw Exception('mint failed (5xx)');
            return 'tok-fresh';
          },
          backoff: JitterBackoff(random: () => 1.0),
          connect: (url, _) {
            urls.add(url);
            return FakeConn()..connectOk();
          },
        );
        client.start();
        async.flushMicrotasks();

        expect(urls, isEmpty); // no header-only connection attempt
        expect(client.state, WsConnectionState.waitingRetry);
        expect(mintCalls, 1);

        async.elapse(const Duration(seconds: 1));
        async.flushMicrotasks();

        expect(urls, hasLength(1));
        expect(urls.first.queryParameters['token'], 'tok-fresh');
        expect(client.state, WsConnectionState.connected);

        client.dispose();
        async.flushMicrotasks();
      });
    });

    test(
      'a rejected handshake (401) invalidates the token before retrying',
      () {
        fakeAsync((async) {
          var invalidated = 0;
          final conns = <FakeConn>[];
          final client = WsClient(
            url: Uri.parse('wss://example/api/v1/ws'),
            authHeaders: () async => const {},
            queryToken: () async => 'tok',
            invalidateQueryToken: () => invalidated++,
            backoff: JitterBackoff(random: () => 1.0),
            connect: (_, _) {
              final c = FakeConn();
              conns.add(c);
              return c;
            },
          );
          client.start();
          async.flushMicrotasks();

          conns[0].connectFail(_rejected(401));
          async.flushMicrotasks();
          expect(invalidated, 1);

          client.dispose();
          async.flushMicrotasks();
        });
      },
    );
  });

  /// Wiring [WsProbe] into the client: what it does is tested separately in
  /// `ws_probe_test.dart`; here only that the client actually calls it is
  /// checked — and that part quietly rots when the client changes.
  group('diagnostic log', () {
    late DiagnosticRecorder recorder;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      recorder = testRecorder(
        facts: const SessionFacts(app: '1.0+1', extra: {'flavor': 'mobile'}),
      );
      // Recording starts OUTSIDE `fakeAsync`: `start()` waits on prefs via
      // a platform channel that the fake event loop won't finish.
      await recorder.start();
      addTearDown(recorder.discard);
    });

    Future<List<Map<String, dynamic>>> wsRecords() async {
      final jsonl = await recorder.stop();
      return [
        for (final line in const LineSplitter().convert(jsonl))
          if (jsonDecode(line) case final Map<String, dynamic> row
              when row['src'] == 'ws')
            row,
      ];
    }

    test(
      'connection lifetime: connect → open → frame → disconnect → retry',
      () async {
        fakeAsync((async) {
          final (:client, :conns) = build(queryToken: () async => 'tok');
          client.start();
          async.flushMicrotasks();
          conns[0].connectOk();
          async.flushMicrotasks();

          conns[0].push(readFixtureString('ws_printer_status.json'));
          async.flushMicrotasks();
          conns[0].serverClose(code: 1006, reason: 'no close frame');
          async.flushMicrotasks();

          client.dispose();
          async.flushMicrotasks();
        });

        final records = await wsRecords();
        expect(
          records.map((r) => r['evt']),
          containsAllInOrder([
            'connect',
            'open',
            'frame',
            'disconnect',
            'retry',
          ]),
        );
        expect(records.first['via'], 'token');
        // The frame went through the client's parser, so the record carries its content.
        final frame = records.firstWhere((r) => r['evt'] == 'frame');
        expect(frame['type'], 'printer_status');
        expect(frame['printer_id'], 1);
        final close = records.firstWhere((r) => r['evt'] == 'disconnect');
        expect(close['reason'], 'remote');
        expect(close['code'], 1006);
        expect(close['close_reason'], 'no close frame');
      },
    );

    test(
      'the client reports its state to the probe, so the snapshot knows it',
      () async {
        fakeAsync((async) {
          final (:client, :conns) = build();
          client.start();
          async.flushMicrotasks();
          conns[0].connectOk();
          async.flushMicrotasks();

          // Same as the recorder does when recording starts — except here
          // recording is already running, so the snapshot is called directly.
          WsProbe.openSession();
          async.flushMicrotasks();

          client.dispose();
          async.flushMicrotasks();
        });

        final snapshot = (await wsRecords()).firstWhere(
          (r) => r['evt'] == 'state',
        );
        expect(snapshot['state'], 'connected');
      },
    );

    test('a rejected handshake comes down with an HTTP status', () async {
      fakeAsync((async) {
        final (:client, :conns) = build();
        client.start();
        async.flushMicrotasks();
        conns[0].connectFail(_rejected(401));
        async.flushMicrotasks();

        client.dispose();
        async.flushMicrotasks();
      });

      final error = (await wsRecords()).firstWhere(
        (r) => r['evt'] == 'connect_error',
      );
      expect(error['phase'], 'handshake');
      expect(error['status'], 401);
      expect(error['cause'], 'WebSocketException');
    });

    test(
      'silence longer than the watchdog is a disconnect with reason idle',
      () async {
        fakeAsync((async) {
          final (:client, :conns) = build();
          client.start();
          async.flushMicrotasks();
          conns[0].connectOk();
          async.flushMicrotasks();

          async.elapse(const Duration(seconds: 60));
          async.flushMicrotasks();

          client.dispose();
          async.flushMicrotasks();
        });

        expect(
          (await wsRecords()).firstWhere(
            (r) => r['evt'] == 'disconnect',
          )['reason'],
          'idle',
        );
      },
    );

    test(
      'going to the background says outright why the socket went quiet',
      () async {
        fakeAsync((async) {
          final (:client, :conns) = build();
          client.start();
          async.flushMicrotasks();
          conns[0].connectOk();
          async.flushMicrotasks();

          client.suspend();
          async.flushMicrotasks();

          client.dispose();
          async.flushMicrotasks();
        });

        final records = await wsRecords();
        expect(
          records.firstWhere((r) => r['evt'] == 'disconnect')['reason'],
          'suspend',
        );
        // Suspending does not schedule a retry — otherwise the log would promise
        // a comeback that won't happen until `resume()`.
        expect(records.map((r) => r['evt']), isNot(contains('retry')));
      },
    );
  });

  group('every kind of frame has its own stream', () {
    // One frame of each kind the client routes, and the stream that must hear it.
    // A kind missing from the client's list of feeds is a frame nobody hears.
    final cases = <(String, String, Stream<Object> Function(WsClient))>[
      (
        'printer_status',
        '{"type":"printer_status","printer_id":1,"data":{"id":1,"name":"A","connected":true,"state":"IDLE"}}',
        (c) => c.statusFrames,
      ),
      (
        'plate_not_empty',
        '{"type":"plate_not_empty","printer_id":1,"printer_name":"A"}',
        (c) => c.plateAlerts,
      ),
      (
        'plate_check_failed',
        '{"type":"plate_check_failed","printer_id":1,"reason":"error"}',
        (c) => c.plateCheckFailures,
      ),
      (
        'print_start',
        '{"type":"print_start","printer_id":1}',
        (c) => c.printEvents,
      ),
      (
        'archive_updated',
        '{"type":"archive_updated","data":{"id":5}}',
        (c) => c.archiveUpdates,
      ),
      (
        'pipeline_run_updated',
        '{"type":"pipeline_run_updated","run":{"id":3}}',
        (c) => c.pipelineRunUpdates,
      ),
      (
        'inventory_changed',
        '{"type":"inventory_changed"}',
        (c) => c.inventoryChanges,
      ),
      (
        'announcements_changed',
        '{"type":"announcements_changed"}',
        (c) => c.announcementChanges,
      ),
      (
        'printer_plates_changed',
        '{"type":"printer_plates_changed","printer_id":4,"data":{}}',
        (c) => c.platesChanges,
      ),
      (
        'print_confirm_request',
        '{"type":"print_confirm_request","printer_id":1,"data":{"archive_id":5}}',
        (c) => c.confirmRequests,
      ),
      (
        'kill_switch_triggered',
        '{"type":"kill_switch_triggered","printer_id":1}',
        (c) => c.billingAlerts,
      ),
    ];

    for (final (name, frame, streamOf) in cases) {
      test('$name reaches its stream, and only that one', () {
        fakeAsync((async) {
          final (:client, :conns) = build();
          final heard = <String>[];
          final streams = {for (final c in cases) c.$1: c.$3(client)};
          for (final e in streams.entries) {
            e.value.listen((_) => heard.add(e.key));
          }
          client.start();
          async.flushMicrotasks();
          conns[0].connectOk();
          async.flushMicrotasks();

          conns[0].push(frame);
          async.flushMicrotasks();

          expect(heard, [name]);
          expect(streamOf(client), isNotNull);
          client.dispose();
          async.flushMicrotasks();
        });
      });
    }

    test('a disposed client has closed every one of them', () {
      fakeAsync((async) {
        final (:client, :conns) = build();
        var done = 0;
        for (final c in cases) {
          c.$3(client).listen((_) {}, onDone: () => done++);
        }
        client.start();
        async.flushMicrotasks();
        client.dispose();
        async.flushMicrotasks();
        expect(done, cases.length);
      });
    });
  });
}
