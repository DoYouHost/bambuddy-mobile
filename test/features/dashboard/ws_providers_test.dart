import 'dart:async';

import 'package:bambuddy_mobile/core/api/ws_client.dart';
import 'package:clock/clock.dart';
import 'package:bambuddy_mobile/core/models/liveview_camera.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/widget/widget_publisher.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

/// A connection whose frames the test pushes.
class _PushConn implements WsConnection {
  final _frames = StreamController<dynamic>();

  @override
  Future<void> get ready async {}
  @override
  Stream<dynamic> get stream => _frames.stream;
  @override
  void send(String data) {}
  @override
  Future<void> close() async => _frames.close();
  @override
  int? get closeCode => null;
  @override
  String? get closeReason => null;

  void push(String frame) => _frames.add(frame);
}

ProviderContainer _container({WsConnection Function()? connect}) {
  final c = ProviderContainer(
    retry: neverRetry,
    overrides: [
      fakeServerProfileOverride(),
      wsClientProvider.overrideWith((ref) {
        final client = WsClient(
          url: Uri.parse('ws://s.local:8000/api/v1/ws'),
          authHeaders: () async => const {},
          connect: (_, _) => connect?.call() ?? HangingConnection(),
        );
        ref.onDispose(client.dispose);
        return client;
      }),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

PrinterWithStatus _pws(int id, {String? state}) => PrinterWithStatus(
  printer: Printer(id: id, name: 'P$id'),
  status: state == null ? null : PrinterStatus(id: id, state: state),
);

/// Counts how often the fleet is handed to the home-screen widgets.
int Function() _countFleetWrites() {
  TestWidgetsFlutterBinding.ensureInitialized();
  WidgetPublisher.forget();
  var writes = 0;
  const channel = MethodChannel('home_widget');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, (call) async {
    final args = call.arguments;
    if (call.method == 'saveWidgetData' &&
        args is Map &&
        args['id'] == 'fleet') {
      writes++;
    }
    return switch (call.method) {
      'getInstalledWidgets' => <Object?>[],
      'getWidgetData' => null,
      _ => true,
    };
  });
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  return () => writes;
}

void main() {
  test('ingestPoll: polling feeds the same status map as WS', () {
    final c = _container();
    expect(c.read(printerStatusesProvider), isEmpty);

    c.read(printerStatusesProvider.notifier).ingestPoll([
      _pws(1, state: 'RUNNING'),
      _pws(2, state: 'IDLE'),
    ]);

    final map = c.read(printerStatusesProvider);
    expect(map.keys, unorderedEquals([1, 2]));
    expect(map[1]!.isPrinting, isTrue);
    expect(map[2]!.isPrinting, isFalse);
  });

  test(
    'ingestPoll: an entry with no status (null) does not clear an existing one',
    () {
      final c = _container();
      c.read(printerStatusesProvider.notifier).ingestPoll([
        _pws(1, state: 'RUNNING'),
      ]);

      // Next poll: printer 1 now has null (status endpoint failed) — the
      // previous status stays, and the new printer 2 is added.
      c.read(printerStatusesProvider.notifier).ingestPoll([
        _pws(1),
        _pws(2, state: 'IDLE'),
      ]);

      final map = c.read(printerStatusesProvider);
      expect(map[1]!.state, 'RUNNING');
      expect(map[2]!.state, 'IDLE');
    },
  );

  test('back in the app, old statuses wait for the server to answer', () async {
    final writes = _countFleetWrites();
    final store = _container().read(printerStatusesProvider.notifier);
    store.ingestPoll([_pws(1, state: 'RUNNING')]);
    await pumpEventQueue();
    expect(writes(), 1);

    store
      ..suspend()
      ..resume()
      ..retakeWidgets();
    await pumpEventQueue();
    expect(writes(), 1, reason: "the service's is newer");

    store.ingestPoll([_pws(1)]);
    await pumpEventQueue();
    store.retakeWidgets();
    await pumpEventQueue();
    expect(writes(), 1, reason: 'a roster brings no status');

    store.ingestPoll([_pws(1, state: 'RUNNING')]);
    await pumpEventQueue();
    store.retakeWidgets();
    await pumpEventQueue();
    expect(writes(), 3, reason: 'over what the service left');
  });

  test('the last printer deleted meanwhile is taken off the widgets', () async {
    final writes = _countFleetWrites();
    final store = _container().read(printerStatusesProvider.notifier)
      ..ingestPoll([_pws(1, state: 'IDLE')]);
    await pumpEventQueue();
    store
      ..suspend()
      ..resume()
      ..ingestPoll([]);
    await pumpEventQueue();
    expect(writes(), 2);

    store.retakeWidgets();
    await pumpEventQueue();
    expect(writes(), 3, reason: 'over what the service left');
  });

  test('a roster with no status at all leaves the widgets alone', () async {
    final writes = _countFleetWrites();
    final store = _container().read(printerStatusesProvider.notifier);
    store.ingestPoll([_pws(1), _pws(2)]);
    await pumpEventQueue();
    expect(writes(), 0);

    store.ingestPoll([_pws(1, state: 'IDLE'), _pws(2)]);
    await pumpEventQueue();
    expect(writes(), 1);
    store.ingestPoll([_pws(2)]);
    await pumpEventQueue();
    expect(writes(), 2, reason: 'the printer they show was deleted');

    WidgetPublisher.forget();
    store.ingestPoll([]);
    await pumpEventQueue();
    expect(writes(), 3, reason: 'a server with no printers says so');
  });

  test('a poll asked before a frame cannot put the old camera back', () async {
    final conn = _PushConn();
    final c = _container(connect: () => conn);
    final store = c.read(printerStatusesProvider.notifier);
    Future<void> frame(String camera) async {
      conn.push(
        '{"type":"printer_status","printer_id":1,"data":'
        '{"connected":true,"active_camera":"$camera"}}',
      );
      await pumpEventQueue();
    }

    LiveviewCamera? live() => c.read(printerStatusesProvider)[1]?.activeCamera;
    void poll(DateTime askedAt) => store.ingestPoll([
      PrinterWithStatus(
        printer: const Printer(id: 1, name: 'P1'),
        status: const PrinterStatus(
          id: 1,
          activeCamera: LiveviewCamera.chamber,
        ),
      ),
    ], askedAt: askedAt);

    await pumpEventQueue();
    await frame('chamber');
    final askedAt = clock.now();
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await frame('birdseye');
    expect(live(), LiveviewCamera.birdseye);
    poll(askedAt);
    expect(live(), LiveviewCamera.birdseye);
    poll(clock.now().add(const Duration(seconds: 1)));
    expect(live(), LiveviewCamera.chamber, reason: 'a later poll is news');
  });

  test(
    'ingestPoll: a printer removed from the roster disappears from the map',
    () {
      final c = _container();
      c.read(printerStatusesProvider.notifier).ingestPoll([
        _pws(1, state: 'RUNNING'),
        _pws(2, state: 'IDLE'),
      ]);
      expect(c.read(printerStatusesProvider).keys, unorderedEquals([1, 2]));

      // Next poll without printer 2 (deleted on the server) — it disappears
      // from the map, it doesn't stay forever.
      c.read(printerStatusesProvider.notifier).ingestPoll([
        _pws(1, state: 'RUNNING'),
      ]);
      expect(c.read(printerStatusesProvider).keys, [1]);
    },
  );

  group('contact with the server', () {
    // What the card asks before it believes a `connected:false` frame: had the
    // line been up long enough for a second frame to contradict this one?
    test('nothing has arrived yet, so there is no line', () {
      final c = _container();
      expect(c.read(printerStatusesProvider.notifier).inTouchSince, isNull);
    });

    test(
      'the line starts at the first thing that arrives and does not drift',
      () {
        final c = _container();
        final store = c.read(printerStatusesProvider.notifier);
        final opened = DateTime(2026, 9, 3, 12);

        withClock(Clock.fixed(opened), () {
          store.ingestPoll([_pws(1, state: 'RUNNING')]);
        });
        expect(store.inTouchSince, opened);

        // Later frames say the line is still up; they do not restart it. If they
        // did, every frame would look like a fresh reconnection and no
        // disconnect would ever be debounced.
        withClock(Clock.fixed(opened.add(const Duration(minutes: 5))), () {
          store.ingestPoll([_pws(1, state: 'IDLE')]);
        });
        expect(store.inTouchSince, opened);
      },
    );

    test('a poll that carries nothing new is still the line being up', () {
      // This ingest changes no value, so it writes nothing to the map — and it
      // used to leave no trace at all. An idle printer polls like this for
      // hours, which is not the same as being out of touch.
      final c = _container();
      final store = c.read(printerStatusesProvider.notifier);
      final opened = DateTime(2026, 9, 3, 12);
      withClock(Clock.fixed(opened), () {
        store.ingestPoll([_pws(1, state: 'IDLE')]);
      });

      store.lostContact();
      final reopened = opened.add(const Duration(hours: 2));
      withClock(Clock.fixed(reopened), () {
        store.ingestPoll([_pws(1, state: 'IDLE')]); // identical to the above
      });

      expect(store.inTouchSince, reopened);
    });

    test('the first contact after a gap re-asks the server, once', () {
      final c = _container();
      final store = c.read(printerStatusesProvider.notifier);
      int epoch() => c.read(serverContactEpochProvider);

      store.ingestPoll([_pws(1, state: 'IDLE')]);
      store.ingestPoll([_pws(1, state: 'RUNNING')]);
      expect(epoch(), 1, reason: 'only the first frame is regained contact');

      store.lostContact();
      store.ingestPoll([_pws(1, state: 'RUNNING')]);
      expect(epoch(), 2);
    });

    test('a new socket starts a new line', () {
      // The notifier survives its own rebuild; without a reset the first frame
      // over a new socket would be taken as the old line still being up.
      final c = _container();
      c.read(printerStatusesProvider.notifier).ingestPoll([_pws(1)]);
      expect(c.read(serverContactEpochProvider), 1);

      c.invalidate(wsClientProvider);
      c.read(printerStatusesProvider);
      final store = c.read(printerStatusesProvider.notifier);
      expect(store.inTouchSince, isNull);

      store.ingestPoll([_pws(1)]);
      expect(c.read(serverContactEpochProvider), 2);
    });

    test('going to the background drops the line', () {
      final c = _container();
      final store = c.read(printerStatusesProvider.notifier);
      store.ingestPoll([_pws(1, state: 'IDLE')]);
      expect(store.inTouchSince, isNotNull);

      store.suspend();
      expect(store.inTouchSince, isNull);
    });
  });

  group('plateGateAcknowledged', () {
    // The printer this matters for is off: Auto Power Off cut its power when the
    // print ended, so the server has no MQTT client for it and pushes no frame
    // when the gate goes down. Without the local drop the banner would sit there
    // until the next REST poll — a minute, with the socket up.
    test(
      'lowers the gate on an offline printer without waiting for a poll',
      () {
        final c = _container();
        c.read(printerStatusesProvider.notifier).ingestPoll([
          PrinterWithStatus(
            printer: const Printer(id: 1, name: 'P1'),
            status: const PrinterStatus(
              id: 1,
              connected: false,
              awaitingPlateClear: true,
              model: 'X1C',
            ),
          ),
        ]);
        expect(c.read(printerStatusesProvider)[1]!.awaitingPlateClear, isTrue);

        c.read(printerStatusesProvider.notifier).plateGateAcknowledged(1);

        final after = c.read(printerStatusesProvider)[1]!;
        expect(after.awaitingPlateClear, isFalse);
        expect(after.connected, isFalse); // nothing else invented
        expect(after.model, 'X1C');
      },
    );

    test('a printer that is not waiting is left alone', () {
      final c = _container();
      c.read(printerStatusesProvider.notifier).ingestPoll([
        _pws(1, state: 'IDLE'),
      ]);
      final before = c.read(printerStatusesProvider);

      c.read(printerStatusesProvider.notifier).plateGateAcknowledged(1);
      c
          .read(printerStatusesProvider.notifier)
          .plateGateAcknowledged(7); // unknown

      expect(c.read(printerStatusesProvider), same(before));
    });
  });

  group('what the server announces', () {
    test('an inventory frame tells the shelf it is out of date', () async {
      // The spool screen re-reads on this; before, a spool edited on the web
      // stayed invisible until the user pulled the list down.
      late _PushConn conn;
      final c = ProviderContainer(
        retry: neverRetry,
        overrides: [
          fakeServerProfileOverride(),
          wsClientProvider.overrideWith((ref) {
            final client = WsClient(
              url: Uri.parse('ws://s.local:8000/api/v1/ws'),
              authHeaders: () async => const {},
              connect: (_, _) => conn = _PushConn(),
            );
            ref.onDispose(client.dispose);
            return client;
          }),
        ],
      );
      addTearDown(c.dispose);
      c.read(printerStatusesProvider);
      await pumpEventQueue();
      expect(c.read(inventoryChangedProvider), 0);

      conn.push('{"type":"inventory_changed"}');
      await pumpEventQueue();

      expect(c.read(inventoryChangedProvider), 1);
    });

    test('an archive frame does the same for the archive', () async {
      late _PushConn conn;
      final c = ProviderContainer(
        retry: neverRetry,
        overrides: [
          fakeServerProfileOverride(),
          wsClientProvider.overrideWith((ref) {
            final client = WsClient(
              url: Uri.parse('ws://s.local:8000/api/v1/ws'),
              authHeaders: () async => const {},
              connect: (_, _) => conn = _PushConn(),
            );
            ref.onDispose(client.dispose);
            return client;
          }),
        ],
      );
      addTearDown(c.dispose);
      c.read(printerStatusesProvider);
      await pumpEventQueue();

      conn.push('{"type":"archive_updated","data":{"id":7}}');
      await pumpEventQueue();

      expect(c.read(archiveChangedProvider), 1);
    });
  });
}
