import 'dart:async';

import 'package:bambuddy_mobile/core/watch/wear_rpc.dart';
import 'package:bambuddy_mobile/wear/wear_transport.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import '../helpers/fake_watch_connectivity.dart';

void main() {
  group('RelayTransport', () {
    late FakeWatchConnectivity watch;
    late RelayTransport relay;

    setUp(() {
      watch = FakeWatchConnectivity();
      relay = RelayTransport(watch, timeout: const Duration(milliseconds: 100));
    });

    tearDown(() => relay.dispose());

    test(
      'getFleet round-trip: request encoded, reply parsed into models',
      () async {
        watch.autoRespond = (req) => WearRpcResponse.ok(req['id'] as String, {
          'printers': [
            {
              'printer': {'id': 1, 'name': 'X1C'},
              'status': {'id': 1, 'connected': true, 'progress': 42},
            },
            {
              'printer': {'id': 2, 'name': 'P1S'},
              // no status → offline card
            },
          ],
          'queuePending': 3,
        }).encode();
        final fleet = await relay.getFleet();
        expect(fleet.printers, hasLength(2));
        expect(fleet.printers.first.printer.name, 'X1C');
        expect(fleet.printers.first.status, isNotNull);
        expect(fleet.printers.last.status, isNull);
        expect(fleet.queuePending, 3);
        // The wire request was a getFleet with the RPC envelope.
        expect(watch.sent.single['action'], 'getFleet');
        expect(watch.sent.single['kind'], 'req');
      },
    );

    test('missing queuePending (older phone) → null, not zero', () async {
      watch.autoRespond = (req) => WearRpcResponse.ok(req['id'] as String, {
        'printers': <dynamic>[],
      }).encode();
      final fleet = await relay.getFleet();
      expect(fleet.queuePending, isNull);
    });

    test('getServerVersion round-trip', () async {
      watch.autoRespond = (req) => WearRpcResponse.ok(req['id'] as String, {
        'version': '1.2.6b1',
      }).encode();

      expect(await relay.getServerVersion(), '1.2.6b1');
      expect(watch.sent.single['action'], 'getServerVersion');
    });

    test('a phone that read no version → null, not an error', () async {
      // The phone answers ok with nothing in it when its server has no version
      // route; that is an answer the footer can print, not a failure.
      watch.autoRespond = (req) =>
          WearRpcResponse.ok(req['id'] as String, const {}).encode();

      expect(await relay.getServerVersion(), isNull);
    });

    test('a phone too old for the action never replies', () async {
      // It cannot decode an action it does not know, so it stays silent and
      // the watch's own timeout is what ends the wait — the same fallback path
      // every read has.
      await expectLater(
        relay.getServerVersion(),
        throwsA(isA<WearRelayTimeout>()),
      );
    });

    test('a switch waits as long as a slow plug takes', () async {
      final done = relay.setPlug(7, 3, on: false);
      await pumpEventQueue();
      // Past the normal deadline, which a command to a slow plug outlasts.
      await Future<void>.delayed(const Duration(milliseconds: 300));
      watch.deliver(
        WearRpcResponse.ok(watch.sent.single['id'] as String).encode(),
      );

      await done;
      expect(watch.sent.single['action'], 'plugOff');
      expect(watch.sent.single['plugId'], 3);
    });

    test('command sends printerId and resolves on ok', () async {
      watch.autoRespond = (req) =>
          WearRpcResponse.ok(req['id'] as String).encode();
      await relay.pause(7);
      expect(watch.sent.single['action'], 'pause');
      expect(watch.sent.single['printerId'], 7);
    });

    test('unreachable phone → WearRelayUnreachable without sending', () async {
      watch.reachable = false;
      await expectLater(relay.getFleet(), throwsA(isA<WearRelayUnreachable>()));
      expect(watch.sent, isEmpty);
    });

    test('no reply within timeout → WearRelayTimeout', () async {
      await expectLater(relay.getFleet(), throwsA(isA<WearRelayTimeout>()));
    });

    test('dispose ends a call still waiting instead of stranding it', () async {
      // A profile change rebuilds the transport provider, which disposes this
      // under whatever is on the bridge. The reply can no longer be delivered,
      // so the deadline — 30 s here, and up to 15 s in the app — would be spent
      // waiting for nothing.
      final long = RelayTransport(watch, timeout: const Duration(seconds: 30));
      final call = long.getFleet();
      await pumpEventQueue();
      expect(watch.sent, hasLength(1));

      long.dispose();

      await expectLater(call, throwsA(isA<WearRelayTimeout>()));
    });

    test('disposed while asking whether the phone is there', () async {
      // The window `dispose` cannot sweep: the call has not registered itself
      // yet, so it would go on to send into a bridge whose reply listener is
      // already cancelled and then wait out the whole deadline.
      final gate = Completer<bool>();
      watch.reachableGate = gate;
      final call = relay.getFleet();
      await pumpEventQueue();

      relay.dispose();
      gate.complete(true);

      await expectLater(call, throwsA(isA<WearRelayUnreachable>()));
      expect(watch.sent, isEmpty, reason: 'nothing goes out on a dead bridge');
    });

    test('a reachability check that never answers ends the call', () async {
      // Everything else in a relay call is bounded — the reply by `timeout`,
      // the REST fallback by Dio — so a hung channel here was the one way a
      // poll could stay out forever, and `refresh` cancels its tick on the way
      // in: nothing was left to try again.
      watch.hangReachable = true;
      await expectLater(
        RelayTransport(
          watch,
          channelTimeout: const Duration(milliseconds: 20),
        ).getFleet(),
        throwsA(isA<WearRelayUnreachable>()),
      );
      expect(watch.sent, isEmpty);
    });

    test('a send that never returns is a timeout, not unreachable', () async {
      // The distinction is the whole retry policy: unreachable licenses a
      // repeat over REST, and a write that may well have landed on the phone
      // must not license one for a command.
      watch.hangSend = true;
      await expectLater(
        RelayTransport(
          watch,
          channelTimeout: const Duration(milliseconds: 20),
        ).pause(1),
        throwsA(isA<WearRelayTimeout>()),
      );
    });

    test('reply with a different id is ignored (still times out)', () async {
      watch.autoRespond = (req) =>
          const WearRpcResponse.ok('some-other-id').encode();
      await expectLater(relay.pause(1), throwsA(isA<WearRelayTimeout>()));
    });

    test(
      'phone-unconfigured maps to WearRelayUnreachable (safe to fall back)',
      () async {
        watch.autoRespond = (req) => WearRpcResponse.failure(
          req['id'] as String,
          'phone-unconfigured',
        ).encode();
        await expectLater(
          relay.getFleet(),
          throwsA(isA<WearRelayUnreachable>()),
        );
      },
    );

    test('says which server it means, and "other-server" falls back', () async {
      watch.autoRespond = (req) =>
          WearRpcResponse.failure(req['id'] as String, 'other-server').encode();
      final tagged = RelayTransport(watch, server: 'abc');
      addTearDown(tagged.dispose);

      // Unreachable is what lets even a command go over the watch's own REST:
      // the phone ran nothing.
      await expectLater(tagged.stop(1), throwsA(isA<WearRelayUnreachable>()));
      expect(watch.sent.single['server'], 'abc');
    });

    test('empty-queue maps to StateError, same as the REST path', () async {
      watch.autoRespond = (req) =>
          WearRpcResponse.failure(req['id'] as String, 'empty-queue').encode();
      await expectLater(
        relay.startNext(1),
        throwsA(
          isA<StateError>().having((e) => e.message, 'message', 'empty-queue'),
        ),
      );
    });

    test(
      'wake ack pushes the deadline out: a late reply still lands',
      () async {
        // A phone that was dead acks first and answers only after the base
        // deadline has passed — the case the ack exists for.
        watch.autoRespond = (req) {
          final id = req['id'] as String;
          Timer(
            const Duration(milliseconds: 300),
            () => watch.deliver(WearRpcResponse.ok(id).encode()),
          );
          return WearRpcAck(id).encode();
        };
        await relay.pause(1);
      },
    );

    test('an acked request still gives up in the end', () async {
      relay = RelayTransport(
        watch,
        timeout: const Duration(milliseconds: 50),
        wakeTimeout: const Duration(milliseconds: 150),
      );
      watch.autoRespond = (req) => WearRpcAck(req['id'] as String).encode();
      await expectLater(relay.pause(1), throwsA(isA<WearRelayTimeout>()));
    });

    test('ack for another id does not extend this request', () async {
      watch.autoRespond = (req) => const WearRpcAck('some-other-id').encode();
      await expectLater(relay.pause(1), throwsA(isA<WearRelayTimeout>()));
    });

    test(
      'other remote errors surface as WearRelayRemoteError with the code',
      () async {
        watch.autoRespond = (req) =>
            WearRpcResponse.failure(req['id'] as String, 'forbidden').encode();
        await expectLater(
          relay.stop(1),
          throwsA(
            isA<WearRelayRemoteError>().having(
              (e) => e.code,
              'code',
              'forbidden',
            ),
          ),
        );
      },
    );
  });

  group('HybridWearTransport', () {
    test('relay success → no REST call, lastMode=relay', () async {
      final relay = FakeWearTransport();
      final rest = FakeWearTransport();
      final hybrid = HybridWearTransport(relay: relay, rest: rest);
      await hybrid.getFleet();
      expect(relay.calls, ['getFleet']);
      expect(rest.calls, isEmpty);
      expect(hybrid.lastMode, WearTransportMode.relay);
    });

    test(
      'no relay (demo) goes straight to REST, and never asks the phone',
      () async {
        // Demo lives in this process. A phone answering the relay would answer
        // from its own server, so a demo watch would list the real fleet.
        final rest = FakeWearTransport();
        final hybrid = HybridWearTransport.restOnly(rest);

        await hybrid.getFleet();
        await hybrid.pause(1);

        expect(rest.calls, ['getFleet', 'pause:1']);
        expect(hybrid.lastMode, WearTransportMode.rest);
      },
    );

    test('read falls back to REST on unreachable AND on timeout', () async {
      for (final error in [WearRelayUnreachable(), WearRelayTimeout()]) {
        final rest = FakeWearTransport();
        final hybrid = HybridWearTransport(
          relay: FakeWearTransport(error: error),
          rest: rest,
        );
        await hybrid.getFleet();
        expect(rest.calls, ['getFleet'], reason: '$error');
        expect(hybrid.lastMode, WearTransportMode.rest);
      }
    });

    test('every method carries the action whose policy it wants', () async {
      // The action argument feeds exactly one expression in `_run` —
      // `mayRepeatOverRest` — so a method handed the wrong one is not a
      // cosmetic slip: it decides whether a timed-out call is run a second
      // time over REST. One table rather than nine near-identical tests,
      // because what is being pinned is one rule applied nine times.
      final methods =
          <(String, WearRpcAction, Future<void> Function(WearTransport))>[
            ('getFleet', WearRpcAction.getFleet, (t) => t.getFleet()),
            (
              'getServerVersion',
              WearRpcAction.getServerVersion,
              (t) => t.getServerVersion(),
            ),
            ('pause:1', WearRpcAction.pause, (t) => t.pause(1)),
            ('resume:1', WearRpcAction.resume, (t) => t.resume(1)),
            ('stop:1', WearRpcAction.stop, (t) => t.stop(1)),
            ('clearPlate:1', WearRpcAction.clearPlate, (t) => t.clearPlate(1)),
            ('startNext:1', WearRpcAction.startNext, (t) => t.startNext(1)),
            (
              'clearHmsErrors:1',
              WearRpcAction.hmsClear,
              (t) => t.clearHmsErrors(1),
            ),
            (
              'executeHmsAction:1:0500:reload:',
              WearRpcAction.hmsAction,
              (t) =>
                  t.executeHmsAction(1, printError: '0500', action: 'reload'),
            ),
          ];

      for (final (name, action, call) in methods) {
        final rest = FakeWearTransport();
        final hybrid = HybridWearTransport(
          relay: FakeWearTransport(error: WearRelayTimeout()),
          rest: rest,
        );

        await call(hybrid).catchError((_) {});

        expect(
          rest.calls,
          action.mayRepeatOverRest ? [name] : isEmpty,
          reason: name,
        );
      }
    });

    group('an unknown version from the phone gets a second opinion', () {
      test('a phone in a dead spot does not settle it for us', () async {
        // The phone answers `ok` with no version both when the server has no
        // such route and when it could not reach the server at all, and an
        // `ok` is what takes the ordinary fallback out of play. A watch with
        // its own connection must not be talked out of using it.
        final rest = FakeWearTransport(serverVersion: '1.2.6');
        final hybrid = HybridWearTransport(
          relay: FakeWearTransport(),
          rest: rest,
        );

        expect(await hybrid.getServerVersion(), '1.2.6');
        expect(rest.calls, ['getServerVersion']);
      });

      test('a phone that answered is believed, and asked once', () async {
        final rest = FakeWearTransport(serverVersion: '9.9.9');
        final hybrid = HybridWearTransport(
          relay: FakeWearTransport(serverVersion: '1.2.6'),
          rest: rest,
        );

        expect(await hybrid.getServerVersion(), '1.2.6');
        expect(rest.calls, isEmpty, reason: 'the relay already answered');
      });

      test('REST that already served is not asked twice', () async {
        // `_run` fell back on its own; there is no third path to try.
        final rest = FakeWearTransport();
        final hybrid = HybridWearTransport(
          relay: FakeWearTransport(error: WearRelayTimeout()),
          rest: rest,
        );

        expect(await hybrid.getServerVersion(), isNull);
        expect(rest.calls, ['getServerVersion']);
      });

      test('demo asks its own backend exactly once', () async {
        final rest = FakeWearTransport();
        final hybrid = HybridWearTransport.restOnly(rest);

        expect(await hybrid.getServerVersion(), isNull);
        expect(rest.calls, ['getServerVersion']);
      });

      test('a relay-only watch has nowhere else to ask', () async {
        final hybrid = HybridWearTransport(relay: FakeWearTransport());

        expect(await hybrid.getServerVersion(), isNull);
      });

      test('our own connection failing leaves the unknown standing', () async {
        final hybrid = HybridWearTransport(
          relay: FakeWearTransport(),
          rest: FakeWearTransport(error: WearRelayUnreachable()),
        );

        expect(await hybrid.getServerVersion(), isNull);
      });
    });

    test('a silent old phone hands the version read to REST', () async {
      // The whole reason the new action is classified as a read: a phone that
      // cannot decode it answers nothing, and a watch with a profile of its
      // own asks the server itself instead of showing "unknown".
      final rest = FakeWearTransport(serverVersion: '1.2.6');
      final hybrid = HybridWearTransport(
        relay: FakeWearTransport(error: WearRelayTimeout()),
        rest: rest,
      );

      expect(await hybrid.getServerVersion(), '1.2.6');
      expect(rest.calls, ['getServerVersion']);
    });

    test(
      'command falls back on unreachable (definitely not executed)',
      () async {
        final rest = FakeWearTransport();
        final hybrid = HybridWearTransport(
          relay: FakeWearTransport(error: WearRelayUnreachable()),
          rest: rest,
        );
        await hybrid.pause(1);
        expect(rest.calls, ['pause:1']);
      },
    );

    test('command does NOT fall back on timeout (may have executed)', () async {
      final rest = FakeWearTransport();
      final hybrid = HybridWearTransport(
        relay: FakeWearTransport(error: WearRelayTimeout()),
        rest: rest,
      );
      await expectLater(hybrid.startNext(1), throwsA(isA<WearRelayTimeout>()));
      expect(rest.calls, isEmpty);
    });

    test('remote errors propagate without REST retry', () async {
      final rest = FakeWearTransport();
      final hybrid = HybridWearTransport(
        relay: FakeWearTransport(error: WearRelayRemoteError('forbidden')),
        rest: rest,
      );
      await expectLater(
        hybrid.clearPlate(1),
        throwsA(isA<WearRelayRemoteError>()),
      );
      expect(rest.calls, isEmpty);
    });

    test('no REST configured → relay error propagates', () async {
      final hybrid = HybridWearTransport(
        relay: FakeWearTransport(error: WearRelayUnreachable()),
        rest: null,
      );
      await expectLater(
        hybrid.getFleet(),
        throwsA(isA<WearRelayUnreachable>()),
      );
    });
  });
}
