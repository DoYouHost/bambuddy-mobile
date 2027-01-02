import 'package:bambuddy_mobile/core/watch/wear_rpc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WearRpcRequest', () {
    test('round-trips a command request', () {
      final req = WearRpcRequest.create(WearRpcAction.pause, printerId: 3);
      final decoded = WearRpcRequest.decode(req.encode())!;
      expect(decoded.id, req.id);
      expect(decoded.action, WearRpcAction.pause);
      expect(decoded.printerId, 3);
    });

    test('getFleet carries no printerId key (Data Layer rejects nulls)', () {
      final map = WearRpcRequest.create(WearRpcAction.getFleet).encode();
      expect(map.containsKey('printerId'), isFalse);
      expect(map['v'], wearRpcVersion);
      expect(map['kind'], 'req');
      final decoded = WearRpcRequest.decode(map)!;
      expect(decoded.action, WearRpcAction.getFleet);
      expect(decoded.printerId, isNull);
    });

    test('the server it is for survives the trip, and may be absent', () {
      final tagged = WearRpcRequest.create(
        WearRpcAction.pause,
        printerId: 1,
        server: 'abc',
      );
      expect(WearRpcRequest.decode(tagged.encode())!.server, 'abc');

      final older = WearRpcRequest.create(WearRpcAction.pause, printerId: 1);
      expect(older.encode().keys, isNot(contains('server')));
      expect(WearRpcRequest.decode(older.encode())!.server, isNull);
    });

    test('create() generates unique ids', () {
      final a = WearRpcRequest.create(WearRpcAction.getFleet);
      final b = WearRpcRequest.create(WearRpcAction.getFleet);
      expect(a.id, isNot(b.id));
    });

    test('response map decodes to null (shared stream carries both kinds)', () {
      final res = const WearRpcResponse.ok('x', {'a': 1}).encode();
      expect(WearRpcRequest.decode(res), isNull);
    });

    test('unknown action → null (newer watch vs older phone)', () {
      expect(
        WearRpcRequest.decode(const {
          'kind': 'req',
          'id': 'x',
          'action': 'reboot',
        }),
        isNull,
      );
    });

    test('foreign/malformed maps → null', () {
      expect(WearRpcRequest.decode(const {}), isNull);
      expect(WearRpcRequest.decode(const {'foo': 1}), isNull);
      expect(
        WearRpcRequest.decode(const {'kind': 'req', 'action': 'pause'}),
        isNull, // missing id
      );
    });
  });

  group('WearRpcResponse', () {
    test('round-trips ok with data', () {
      final res = const WearRpcResponse.ok('id1', {
        'printers': [
          {
            'printer': {'id': 1, 'name': 'X1C'},
            'status': {'progress': 42},
          },
        ],
      });
      final decoded = WearRpcResponse.decode(res.encode())!;
      expect(decoded.id, 'id1');
      expect(decoded.ok, isTrue);
      expect(decoded.error, isNull);
      final printers = decoded.data!['printers'] as List;
      final first = printers.first as Map<String, dynamic>;
      expect((first['printer'] as Map<String, dynamic>)['name'], 'X1C');
    });

    test('round-trips failure with error code', () {
      final decoded = WearRpcResponse.decode(
        const WearRpcResponse.failure('id2', 'empty-queue').encode(),
      )!;
      expect(decoded.ok, isFalse);
      expect(decoded.error, 'empty-queue');
      expect(decoded.data, isNull);
    });

    test('ok command response without data (pause/resume/...)', () {
      final map = const WearRpcResponse.ok('id3').encode();
      expect(map.containsKey('data'), isFalse);
      final decoded = WearRpcResponse.decode(map)!;
      expect(decoded.ok, isTrue);
      expect(decoded.data, isNull);
    });

    test('decodes EventChannel-shaped maps: nested Map<Object?,Object?> '
        'become Map<String,dynamic>', () {
      // Simulate what the plugin delivers: only the top map is string-keyed.
      final wire = <Object?, Object?>{
        'v': 1,
        'kind': 'res',
        'id': 'id4',
        'ok': true,
        'data': <Object?, Object?>{
          'printers': <Object?>[
            <Object?, Object?>{
              'printer': <Object?, Object?>{'id': 7, 'name': 'P1S'},
            },
          ],
        },
      };
      final decoded = WearRpcResponse.decode(wire)!;
      final printers = decoded.data!['printers'] as List;
      // The whole subtree must be Map<String, dynamic> so model fromJson works.
      final first = printers.first as Map<String, dynamic>;
      final printer = first['printer'] as Map<String, dynamic>;
      expect(printer['id'], 7);
    });

    test('request map decodes to null', () {
      final req = WearRpcRequest.create(WearRpcAction.stop, printerId: 1);
      expect(WearRpcResponse.decode(req.encode()), isNull);
    });
  });

  /// The relay carries the server's own explanation so the watch can show the
  /// same sentence the phone would. Optional on purpose: the envelope is
  /// documented as additive, and a watch paired with an older phone must keep
  /// working on the code alone.
  group('the failure reason', () {
    test('round-trips when the phone sent one', () {
      final res = WearRpcResponse.failure(
        'abc',
        'forbidden',
        reason: "API key does not have 'can_control_printer' permission",
      );

      final back = WearRpcResponse.decode(res.encode())!;

      expect(back.ok, isFalse);
      expect(back.error, 'forbidden');
      expect(back.reason, contains('can_control_printer'));
    });

    test('an older phone omits the field and decoding still succeeds', () {
      // Exactly what a pre-field phone puts on the wire.
      final legacy = {
        'v': wearRpcVersion,
        'kind': 'res',
        'id': 'abc',
        'ok': false,
        'error': 'forbidden',
      };

      final back = WearRpcResponse.decode(legacy)!;

      expect(back.error, 'forbidden');
      expect(back.reason, isNull);
    });

    test('an empty reason reads as none rather than as an empty sentence', () {
      final back = WearRpcResponse.decode({
        'v': wearRpcVersion,
        'kind': 'res',
        'id': 'abc',
        'ok': false,
        'error': 'forbidden',
        'reason': '',
      })!;

      expect(back.reason, isNull);
    });

    test('a success carries none', () {
      final back = WearRpcResponse.decode(
        const WearRpcResponse.ok('abc', {'x': 1}).encode(),
      )!;

      expect(back.reason, isNull);
      expect(back.ok, isTrue);
    });
  });

  group('WearRpcAck', () {
    test('round-trips, and its state defaults to waking', () {
      const ack = WearRpcAck('abc');
      final decoded = WearRpcAck.decode(ack.encode())!;
      expect(decoded.id, 'abc');
      expect(decoded.state, wearRpcAckWaking);
    });

    test('an unknown state still reads as an ack', () {
      // Any ack means "someone is on it"; a future state must not read as
      // silence on a watch that predates it.
      final decoded = WearRpcAck.decode(
        const WearRpcAck('abc', state: 'from-the-future').encode(),
      );
      expect(decoded, isNotNull);
      expect(decoded!.state, 'from-the-future');
    });

    test('is invisible to the request and response decoders', () {
      // This is why the ack is a new kind and not a field: a watch or phone
      // built before it exists drops it and keeps behaving exactly as it did.
      final map = const WearRpcAck('abc').encode();
      expect(WearRpcRequest.decode(map), isNull);
      expect(WearRpcResponse.decode(map), isNull);
    });

    test('the other two kinds do not decode as an ack', () {
      expect(
        WearRpcAck.decode(WearRpcRequest.create(WearRpcAction.pause).encode()),
        isNull,
      );
      expect(
        WearRpcAck.decode(const WearRpcResponse.ok('abc').encode()),
        isNull,
      );
    });
  });

  group('the sender version', () {
    test('a request carries this build\'s version', () {
      final req = WearRpcRequest.create(WearRpcAction.pause);
      expect(req.version, wearRpcVersion);
      expect(WearRpcRequest.decode(req.encode())!.version, wearRpcVersion);
    });

    test('a watch that sent v1 decodes as v1, not as this build', () {
      final map = WearRpcRequest.create(WearRpcAction.startNext).encode()
        ..['v'] = 1;
      expect(WearRpcRequest.decode(map)!.version, 1);
    });

    test('a request re-encodes the version it carries, not this build\'s', () {
      // Every encode in the app today is of a freshly built request, so this
      // costs nothing now — but the field is what the wake gate reads, and a
      // forwarding or echo path that re-encoded a decoded request would hand
      // the phone a v1 watch dressed as wake-aware.
      const v1 = WearRpcRequest(
        id: 'r1',
        action: WearRpcAction.startNext,
        version: 1,
      );

      expect(v1.encode()['v'], 1);
      expect(WearRpcRequest.decode(v1.encode())!.version, 1);
    });

    test('a map with no version reads as the oldest one', () {
      final map = WearRpcRequest.create(WearRpcAction.pause).encode()
        ..remove('v');
      expect(WearRpcRequest.decode(map)!.version, 1);
    });
  });

  group('the retry policy', () {
    test(
      'every action is classified, and startNext is the destructive one',
      () {
        const reads = {
          WearRpcAction.getFleet,
          WearRpcAction.getServerVersion,
          WearRpcAction.getPlug,
          WearRpcAction.queueRead,
        };
        const destructive = {
          WearRpcAction.startNext,
          WearRpcAction.queueDuplicate,
        };
        for (final action in reads) {
          expect(action.retry, WearRpcRetry.read, reason: action.name);
        }
        for (final action in destructive) {
          expect(action.retry, WearRpcRetry.destructive, reason: action.name);
        }
        for (final action in WearRpcAction.values) {
          if (reads.contains(action) || destructive.contains(action)) {
            continue;
          }
          expect(action.retry, WearRpcRetry.idempotent, reason: action.name);
        }
      },
    );

    test('the watch repeats only a read over REST', () {
      // Not even a pause: a timed-out command may have run on the phone, and
      // the watch cannot tell that from a phone that never heard it.
      expect(WearRpcAction.getFleet.mayRepeatOverRest, isTrue);
      expect(WearRpcAction.pause.mayRepeatOverRest, isFalse);
      expect(WearRpcAction.startNext.mayRepeatOverRest, isFalse);
    });

    test('the wake gate reads the sender version and the table together', () {
      const pauseV1 = WearRpcRequest(
        id: 'x',
        action: WearRpcAction.pause,
        version: 1,
      );
      const startV1 = WearRpcRequest(
        id: 'x',
        action: WearRpcAction.startNext,
        version: 1,
      );
      const startNow = WearRpcRequest(
        id: 'x',
        action: WearRpcAction.startNext,
        version: wearRpcWakeAwareVersion,
      );

      expect(pauseV1.mayRunOnWake, isTrue);
      // The v1 watch stopped waiting long ago; its user's next tap would be
      // the second start.
      expect(startV1.mayRunOnWake, isFalse);
      // This one waits for the ack, so it will see the answer to this run.
      expect(startNow.mayRunOnWake, isTrue);
    });

    test('a woken phone runs everything except the destructive one', () {
      // It knows nothing has run yet, so the only question is what the user's
      // retry would add — and that is a plate only for startNext.
      expect(WearRpcAction.pause.isRepeatSafe, isTrue);
      expect(WearRpcAction.hmsAction.isRepeatSafe, isTrue);
      expect(WearRpcAction.startNext.isRepeatSafe, isFalse);
    });
  });

  group('deepSanitize', () {
    test('strips nulls recursively and re-keys maps', () {
      final out =
          deepSanitize({
                'a': 1,
                'b': null,
                'nested': {'x': null, 'y': 'z'},
                'list': [
                  {'k': null, 'v': 2},
                  3,
                ],
              })
              as Map<String, dynamic>;
      expect(out.containsKey('b'), isFalse);
      expect((out['nested'] as Map<String, dynamic>).containsKey('x'), isFalse);
      expect((out['nested'] as Map<String, dynamic>)['y'], 'z');
      final list = out['list'] as List;
      expect((list.first as Map<String, dynamic>)['v'], 2);
      expect(list[1], 3);
    });
  });
}
