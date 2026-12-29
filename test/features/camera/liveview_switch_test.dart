import 'dart:async';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/ws_client.dart';
import 'package:bambuddy_mobile/core/models/liveview_camera.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/camera/liveview_switch.dart';
import 'package:bambuddy_mobile/features/dashboard/controls_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

const _chamber = LiveviewCamera.chamber;
const _birdseye = LiveviewCamera.birdseye;

PrinterStatus _status({
  LiveviewCamera? active = _chamber,
  bool connected = true,
  List<LiveviewCamera>? cameras = const [_chamber, _birdseye],
  String? state,
}) => PrinterStatus(
  id: 1,
  connected: connected,
  cameras: cameras,
  activeCamera: active,
  state: state,
);

({ProviderContainer c, RecordingCommands commands}) _setUp({
  bool watched = true,
}) {
  final commands = RecordingCommands();
  final c = ProviderContainer(
    retry: neverRetry,
    overrides: [
      serverProfileProvider.overrideWith(
        () => SwitchableProfile.at('http://a.lan'),
      ),
      printerCommandsRepositoryProvider.overrideWithValue(commands),
      wsClientProvider.overrideWith((ref) {
        final client = WsClient(
          url: Uri.parse('ws://s.local:8000/api/v1/ws'),
          authHeaders: () async => const {},
          connect: (_, _) => HangingConnection(),
        );
        ref.onDispose(client.dispose);
        return client;
      }),
    ],
  );
  addTearDown(c.dispose);
  // Watched, as by a screen.
  if (watched) c.listen(liveviewSwitchProvider, (_, _) {});
  return (c: c, commands: commands);
}

void _poll(ProviderContainer c, PrinterStatus status, {DateTime? askedAt}) =>
    c.read(printerStatusesProvider.notifier).ingestPoll([
      PrinterWithStatus(
        printer: const Printer(id: 1, name: 'H2D'),
        status: status,
      ),
    ], askedAt: askedAt);

LiveviewSwitchState _state(ProviderContainer c) =>
    c.read(liveviewSwitchProvider)[1] ?? const LiveviewSwitchState();

LiveviewCamera? _live(ProviderContainer c) =>
    c.read(printerStatusesProvider)[1]?.activeCamera;

const _notConfirmed = ApiException(AppErrorCode.badResponse, statusCode: 504);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('availability', () {
    bool applies(PrinterStatus? s, {bool external = false}) =>
        liveviewSwitchApplies(s, externalCamera: external);

    test('two cameras, connected, the printer\'s own', () {
      expect(applies(_status()), isTrue);
      expect(applies(null), isFalse);
      expect(applies(_status(connected: false)), isFalse);
      expect(applies(_status(cameras: null)), isFalse);
      expect(applies(_status(cameras: const [])), isFalse);
      expect(applies(_status(cameras: const [_chamber])), isFalse);
      expect(applies(_status(), external: true), isFalse);
    });

    test('the detection picker', () {
      bool applies(
        PrinterStatus? s, {
        LiveviewCamera? saved,
        bool? atStart,
        bool external = false,
      }) => detectionCameraPickerApplies(
        Printer(
          id: 1,
          name: 'H2D',
          hasExternalCamera: external,
          detectionCamera: saved,
          detectionCameraAtPrintStart: atStart,
        ),
        s,
      );
      expect(applies(_status()), isTrue);
      expect(applies(_status(), external: true), isFalse);
      expect(applies(_status(cameras: const [_chamber])), isFalse);
      // One camera is an answer; a saved choice does not outrank it.
      expect(
        applies(_status(cameras: const [_chamber]), saved: _birdseye),
        isFalse,
      );
      expect(applies(_status(cameras: const [])), isFalse);
      expect(applies(null, saved: _birdseye), isTrue);
      expect(applies(null, atStart: true), isTrue);
      expect(applies(null, atStart: false), isFalse);
    });
  });

  group('switching', () {
    test('a success writes the status at once and ignores a second tap', () {
      fakeAsync((async) {
        final t = _setUp();
        _poll(t.c, _status());
        t.commands.gate = Completer<void>();
        final notifier = t.c.read(liveviewSwitchProvider.notifier);
        LiveviewResult? first;
        LiveviewResult? second;
        notifier.switchTo(1, _birdseye).then((r) => first = r);
        notifier.switchTo(1, _birdseye).then((r) => second = r);
        notifier.switchTo(1, _chamber);
        async.flushMicrotasks();
        expect(_state(t.c).pending, _birdseye);
        expect(t.commands.calls, ['liveview:1:birdseye']);

        t.commands.gate!.complete();
        async.flushMicrotasks();
        expect(first!.outcome.isOk, isTrue);
        expect(second, isNull);
        expect(_state(t.c).pending, isNull);
        expect(_state(t.c).last, same(first));
        expect(_live(t.c), _birdseye);
      });
    });

    test('the live camera tapped sends nothing', () async {
      final t = _setUp();
      _poll(t.c, _status());
      final result = await t.c
          .read(liveviewSwitchProvider.notifier)
          .switchTo(1, _chamber);
      expect(result, isNull);
      expect(t.commands.calls, isEmpty);
    });

    for (final watched in [true, false]) {
      test('"try again" never reaches another server (watched: $watched)', () {
        fakeAsync((async) {
          final t = _setUp(watched: watched);
          _poll(t.c, _status());
          t.commands.error = _notConfirmed;
          final notifier = t.c.read(liveviewSwitchProvider.notifier);
          LiveviewResult? failed;
          notifier.switchTo(1, _birdseye).then((r) => failed = r);
          async.flushMicrotasks();

          (t.c.read(serverProfileProvider.notifier) as SwitchableProfile)
              .moveTo('http://b.lan');
          LiveviewResult? again;
          notifier.retry(1, failed!).then((r) => again = r);
          async.flushMicrotasks();
          expect(again, isNull);
          expect(t.commands.calls, hasLength(1));
        });
      });
    }

    test('a 504 the status already answered outlives an older poll', () {
      fakeAsync((async) {
        final t = _setUp();
        _poll(t.c, _status());
        t.commands
          ..gate = Completer<void>()
          ..error = _notConfirmed;
        t.c.read(liveviewSwitchProvider.notifier).switchTo(1, _birdseye);
        async.elapse(const Duration(seconds: 1));
        final askedAt = clock.now();
        async.elapse(const Duration(seconds: 1));
        _poll(t.c, _status(active: _birdseye), askedAt: clock.now());
        async.elapse(const Duration(seconds: 1));
        t.commands.gate!.complete();
        async.flushMicrotasks();
        expect(_state(t.c).last!.outcome.isOk, isTrue);

        _poll(t.c, _status(), askedAt: askedAt);
        expect(_live(t.c), _birdseye);
      });
    });

    test('a poll asked before the switch cannot flip it back', () {
      fakeAsync((async) {
        final t = _setUp();
        _poll(t.c, _status());
        final askedAt = clock.now();
        async.elapse(const Duration(seconds: 1));
        t.c.read(liveviewSwitchProvider.notifier).switchTo(1, _birdseye);
        async.flushMicrotasks();

        _poll(t.c, _status(state: 'RUNNING'), askedAt: askedAt);
        expect(_live(t.c), _birdseye);
        expect(t.c.read(printerStatusesProvider)[1]!.state, 'RUNNING');

        async.elapse(const Duration(seconds: 1));
        _poll(t.c, _status(), askedAt: clock.now());
        expect(_live(t.c), _chamber, reason: 'a later poll is the server');
      });
    });

    for (final (ms, confirmed) in [(9900, true), (10100, false)]) {
      test('504, then the camera named after ${ms}ms', () {
        fakeAsync((async) {
          final t = _setUp();
          _poll(t.c, _status());
          t.commands.error = _notConfirmed;
          t.c.read(liveviewSwitchProvider.notifier).switchTo(1, _birdseye);
          async.flushMicrotasks();
          expect(_state(t.c).unconfirmed, _birdseye);
          expect(_state(t.c).unconfirmedUntil, isNotNull);
          expect(_state(t.c).last!.outcome.isOk, isFalse);
          expect(_live(t.c), _chamber);

          async.elapse(Duration(milliseconds: ms));
          _poll(t.c, _status(active: _birdseye));
          expect(_state(t.c).last!.outcome.isOk, confirmed);
          expect(_state(t.c).unconfirmed, confirmed ? isNull : _birdseye);
        });
      });
    }

    test('504 with the camera already named is a success', () async {
      final t = _setUp();
      _poll(t.c, _status());
      t.commands.gate = Completer<void>();
      t.commands.error = _notConfirmed;
      final done = t.c
          .read(liveviewSwitchProvider.notifier)
          .switchTo(1, _birdseye);
      _poll(t.c, _status(active: _birdseye));
      final said = <bool>[];
      t.c.listen(liveviewSwitchProvider.select((m) => m[1]?.last), (_, last) {
        if (last != null) said.add(last.outcome.isOk);
      });
      t.commands.gate!.complete();
      expect((await done)!.outcome.isOk, isTrue);
      expect(said, [true], reason: 'never "not confirmed" first');
      expect(_state(t.c).unconfirmed, isNull);
    });

    test('a failure leaves the status alone and can be tried again', () async {
      final t = _setUp();
      _poll(t.c, _status());
      t.commands.error = const ApiException(
        AppErrorCode.badResponse,
        statusCode: 500,
      );
      final notifier = t.c.read(liveviewSwitchProvider.notifier);
      expect((await notifier.switchTo(1, _birdseye))!.outcome.isOk, isFalse);
      expect(_state(t.c).pending, isNull);
      expect(_state(t.c).unconfirmed, isNull);
      expect(_live(t.c), _chamber);
      expect(
        t.c.read(controlRefusedProvider(ControlPermission.control)),
        isFalse,
      );
      await notifier.switchTo(1, _birdseye);
      expect(t.commands.calls, hasLength(2));
    });

    test('a 403 takes the control permission, as the other controls', () async {
      final t = _setUp();
      _poll(t.c, _status());
      t.commands.error = const AuthException(AppErrorCode.forbidden);
      final result = await t.c
          .read(liveviewSwitchProvider.notifier)
          .switchTo(1, _birdseye);
      expect(result!.outcome.isForbidden, isTrue);
      expect(
        t.c.read(controlRefusedProvider(ControlPermission.control)),
        isTrue,
      );
    });

    test('an app bug clears the pending mark and is rethrown', () async {
      final t = _setUp();
      _poll(t.c, _status());
      t.commands.error = StateError('bug');
      await expectLater(
        t.c.read(liveviewSwitchProvider.notifier).switchTo(1, _birdseye),
        throwsStateError,
      );
      expect(_state(t.c).pending, isNull);
    });

    test(
      'disposed mid-switch, nothing is written and nothing throws',
      () async {
        final t = _setUp();
        _poll(t.c, _status());
        t.commands.gate = Completer<void>();
        final done = t.c
            .read(liveviewSwitchProvider.notifier)
            .switchTo(1, _birdseye);
        t.c.dispose();
        t.commands.gate!.complete();
        expect(await done, isNull);
      },
    );

    test('the server changed mid-switch: the answer is dropped', () async {
      final t = _setUp();
      _poll(t.c, _status());
      t.commands.gate = Completer<void>();
      final done = t.c
          .read(liveviewSwitchProvider.notifier)
          .switchTo(1, _birdseye);
      t.c.invalidate(liveviewSwitchProvider);
      t.c.read(liveviewSwitchProvider);
      t.commands.gate!.complete();
      expect(await done, isNull);
      expect(t.c.read(liveviewSwitchProvider), isEmpty);
      expect(_live(t.c), _chamber);
    });
  });

  group('the change detector', () {
    const idle = LiveviewSwitchState();

    ({LiveviewCamera camera, bool ours})? see(
      LiveviewChangeDetector detector,
      PrinterStatus? status, {
      LiveviewSwitchState own = idle,
      bool external = false,
    }) => detector.observe(status, externalCamera: external, own: own);

    test('the first sighting and a disconnect are no change', () {
      final d = LiveviewChangeDetector();
      expect(see(d, null), isNull);
      expect(see(d, _status()), isNull);
      expect(see(d, _status(active: null, connected: false)), isNull);
      expect(see(d, _status(active: _birdseye, connected: false)), isNull);
      expect(see(d, _status(active: null)), isNull);
      expect(see(d, _status()), isNull, reason: 'the last one named stays');
      expect(see(d, _status(active: _birdseye)), (
        camera: _birdseye,
        ours: false,
      ));
    });

    test('an external camera is ignored and forgets the last one', () {
      final d = LiveviewChangeDetector();
      see(d, _status());
      expect(see(d, _status(active: _birdseye), external: true), isNull);
      expect(see(d, _status(active: _birdseye)), isNull);
    });

    test('a viewer opened after our switch does not claim the next one', () {
      final d = LiveviewChangeDetector();
      final settled = LiveviewSwitchState(
        attempt: 1,
        settled: (
          camera: _birdseye,
          until: clock.now().add(liveviewLateSwitch),
          confirmed: true,
        ),
      );
      expect(see(d, _status(active: _birdseye), own: settled), isNull);
      see(d, _status(), own: settled);
      expect(see(d, _status(active: _birdseye), own: settled)!.ours, isFalse);
    });

    test('nor when it was undone before the viewer opened', () {
      final d = LiveviewChangeDetector();
      final settled = LiveviewSwitchState(
        attempt: 1,
        settled: (
          camera: _birdseye,
          until: clock.now().add(liveviewLateSwitch),
          confirmed: true,
        ),
      );
      expect(see(d, _status(), own: settled), isNull);
      expect(see(d, _status(active: _birdseye), own: settled)!.ours, isFalse);
    });

    test('a switch still unconfirmed when the viewer opens is ours', () {
      final d = LiveviewChangeDetector();
      final late = LiveviewSwitchState(
        attempt: 1,
        settled: (
          camera: _birdseye,
          until: clock.now().add(liveviewLateSwitch),
          confirmed: false,
        ),
      );
      expect(see(d, _status(), own: late), isNull);
      expect(see(d, _status(active: _birdseye), own: late)!.ours, isTrue);
    });

    test('our switch is claimed once', () {
      final d = LiveviewChangeDetector();
      see(d, _status());
      const own = LiveviewSwitchState(attempt: 1, pending: _birdseye);
      expect(see(d, _status(active: _birdseye), own: own)!.ours, isTrue);
      final settled = LiveviewSwitchState(
        attempt: 1,
        settled: (
          camera: _birdseye,
          until: clock.now().add(liveviewLateSwitch),
          confirmed: true,
        ),
      );
      expect(see(d, _status(), own: settled)!.ours, isFalse);
      expect(see(d, _status(active: _birdseye), own: settled)!.ours, isFalse);
    });

    test('a late switch after 504 is ours only within the window', () {
      fakeAsync((async) {
        for (final (ms, ours) in [(9900, true), (10100, false)]) {
          final d = LiveviewChangeDetector();
          see(d, _status());
          final own = LiveviewSwitchState(
            attempt: 1,
            settled: (
              camera: _birdseye,
              until: clock.now().add(liveviewLateSwitch),
              confirmed: false,
            ),
          );
          async.elapse(Duration(milliseconds: ms));
          expect(see(d, _status(active: _birdseye), own: own)!.ours, ours);
        }
      });
    });
  });
}
