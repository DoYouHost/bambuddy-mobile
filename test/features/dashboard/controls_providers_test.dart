import 'dart:async';

import 'package:bambuddy_mobile/core/ams/slot_configuration.dart';
import 'package:bambuddy_mobile/core/api/action_outcome.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/air_purifier.dart';
import 'package:bambuddy_mobile/core/models/ams_filament_preset.dart';
import 'package:bambuddy_mobile/data/ams_slot_config_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/controls_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

ProviderContainer _container(RecordingCommands fake) {
  final c = ProviderContainer(
    retry: neverRetry,
    overrides: [
      fakeServerProfileOverride(),
      printerCommandsRepositoryProvider.overrideWithValue(fake),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

/// Writes down which server each request went to.
class _SlotConfigs extends Fake implements AmsSlotConfigRepository {
  _SlotConfigs(this.server, this.sent, this.filamentSet);

  final String server;
  final List<String> sent;
  final Future<void> filamentSet;

  @override
  Future<String?> configureSlot(
    int printerId, {
    required int amsId,
    required int trayId,
    required SlotConfiguration configuration,
  }) async {
    sent.add('$server filament');
    await filamentSet;
    return null;
  }

  @override
  Future<void> saveSlotPreset(
    int printerId, {
    required int amsId,
    required int trayId,
    required AmsFilamentPreset preset,
    required String presetName,
    String? trayInfoIdx,
  }) async => sent.add('$server name');
}

void main() {
  test(
    'setLight: optimistically sets state and "in-flight", then success',
    () async {
      final fake = RecordingCommands()..gate = Completer<void>();
      final c = _container(fake);
      final notifier = c.read(controlsProvider.notifier);

      final future = notifier.setLight(1, on: true);
      await Future<void>.delayed(Duration.zero); // enter _run up to the gate

      final midFlight = c.read(controlsProvider).pendingFor(1);
      expect(midFlight.light, true, reason: 'optimistic overwrite right away');
      expect(midFlight.isBusy(ControlAction.light), true);

      fake.gate!.complete();
      final result = await future;

      expect(result.isOk, isTrue);
      final after = c.read(controlsProvider).pendingFor(1);
      expect(
        after.isBusy(ControlAction.light),
        false,
        reason: '"in-flight" cleared',
      );
      expect(after.light, true, reason: 'overwrite stays (sticky) for a while');
      expect(fake.calls, ['light:1:true']);
    },
  );

  test('error → rollback: overwrite disappears, no forbidden block', () async {
    final fake = RecordingCommands()
      ..error = const ApiException(AppErrorCode.badResponse);
    final c = _container(fake);

    final result = await c.read(controlsProvider.notifier).setSpeed(1, 3);

    expect(result.isOk, isFalse);
    expect(result.isForbidden, isFalse);
    final st = c.read(controlsProvider);
    expect(st.pendingFor(1).speedLevel, isNull, reason: 'overwrite rollback');
    expect(st.pendingFor(1).isBusy(ControlAction.speed), false);
    expect(st.isRefused(ControlPermission.control), false);
  });

  group('one value of a control', () {
    final values =
        <
          String,
          ({
            Future<ActionOutcome> Function(
              ControlsNotifier n, {
              required bool b,
            })
            send,
            Object? Function(PendingControls p) read,
            Object a,
          })
        >{
          'light': (
            send: (n, {required b}) => n.setLight(1, on: !b),
            read: (p) => p.light,
            a: true,
          ),
          'speed': (
            send: (n, {required b}) => n.setSpeed(1, b ? 4 : 3),
            read: (p) => p.speedLevel,
            a: 3,
          ),
          'nozzle': (
            send: (n, {required b}) =>
                n.setNozzleTemp(1, 'nozzle_2', b ? 210 : 200, nozzle: 1),
            read: (p) => p.tempTarget('nozzle_2'),
            a: 200,
          ),
          'bed': (
            send: (n, {required b}) => n.setBedTemp(1, b ? 70 : 60),
            read: (p) => p.tempTarget('bed'),
            a: 60,
          ),
          'chamber': (
            send: (n, {required b}) => n.setChamberTemp(1, b ? 45 : 40),
            read: (p) => p.tempTarget('chamber'),
            a: 40,
          ),
          'airduct': (
            send: (n, {required b}) => n.setAirduct(1, heating: !b),
            read: (p) => p.airductHeating,
            a: true,
          ),
          'air purifier': (
            send: (n, {required b}) => n.setAirPurifierMode(
              1,
              b ? AirPurifierMode.off : AirPurifierMode.max,
            ),
            read: (p) => p.airPurifierMode,
            a: AirPurifierMode.max,
          ),
          'fan': (
            send: (n, {required b}) => n.setFanSpeed(1, 'aux', b ? 80 : 50),
            read: (p) => p.fanSpeed('aux'),
            a: 50,
          ),
        };
    for (final MapEntry(key: name, :value) in values.entries) {
      test('$name: a refused second command brings the first one back, which '
          'then clears', () {
        fakeAsync((async) {
          final fake = RecordingCommands();
          final c = _container(fake);
          final notifier = c.read(controlsProvider.notifier);
          Object? shown() => value.read(c.read(controlsProvider).pendingFor(1));

          value.send(notifier, b: false);
          async.flushMicrotasks();
          expect(shown(), value.a);

          fake.error = const ApiException(AppErrorCode.badResponse);
          value.send(notifier, b: true);
          expect(shown(), isNot(value.a));
          async.flushMicrotasks();
          expect(shown(), value.a);

          async.elapse(ControlsNotifier.optimisticHold);
          expect(shown(), isNull);
          expect(c.read(controlsProvider).pending, isEmpty);
        });
      });
    }
  });

  test('an unexpected failure still unlocks and rolls back', () async {
    final fake = RecordingCommands()..error = StateError('bug');
    final c = _container(fake);

    await expectLater(
      c.read(controlsProvider.notifier).setSpeed(1, 3),
      throwsStateError,
    );

    final pending = c.read(controlsProvider).pendingFor(1);
    expect(pending.speedLevel, isNull);
    expect(pending.isBusy(ControlAction.speed), isFalse);
  });

  test('air purifier: the mode shows at once and clears later', () {
    fakeAsync((async) {
      final fake = RecordingCommands()..gate = Completer<void>();
      final c = _container(fake);
      final notifier = c.read(controlsProvider.notifier);
      PendingControls pending() => c.read(controlsProvider).pendingFor(8);

      notifier.setAirPurifierMode(8, AirPurifierMode.max);
      async.flushMicrotasks();
      expect(pending().airPurifierMode, AirPurifierMode.max);
      expect(pending().isBusy(ControlAction.airPurifier), isTrue);
      // A second tap while the first is in flight: the latest mode shows.
      notifier.setAirPurifierMode(8, AirPurifierMode.off);
      async.flushMicrotasks();
      expect(pending().airPurifierMode, AirPurifierMode.off);
      // Another control's override does not drop it.
      notifier.setLight(8, on: true);
      notifier.setSpeed(8, 3);
      notifier.setAirduct(8, heating: true);
      async.flushMicrotasks();
      expect(pending().airPurifierMode, AirPurifierMode.off);

      fake.gate!.complete();
      async.flushMicrotasks();
      expect(pending().isBusy(ControlAction.airPurifier), isFalse);
      expect(pending().airPurifierMode, AirPurifierMode.off);
      async.elapse(const Duration(minutes: 1));
      expect(pending().airPurifierMode, isNull);
      expect(fake.calls.take(2), ['airPurifier:8:max', 'airPurifier:8:off']);
    });
  });

  test('air purifier: a refusal takes the mode back', () async {
    final fake = RecordingCommands()
      ..error = const ApiException(AppErrorCode.badResponse);
    final c = _container(fake);

    final result = await c
        .read(controlsProvider.notifier)
        .setAirPurifierMode(8, AirPurifierMode.max);

    expect(result.isOk, isFalse);
    final pending = c.read(controlsProvider).pendingFor(8);
    expect(pending.airPurifierMode, isNull);
    expect(pending.isBusy(ControlAction.airPurifier), isFalse);
  });

  test('403 → refusal and a sticky control block', () async {
    final fake = RecordingCommands()
      ..error = const AuthException(AppErrorCode.forbidden);
    final c = _container(fake);

    final result = await c.read(controlsProvider.notifier).pause(1);

    expect(result.isForbidden, isTrue);
    expect(c.read(controlsProvider).isRefused(ControlPermission.control), true);
    // Lifecycle has no overwrite, but "in-flight" must be cleared.
    expect(
      c.read(controlsProvider).pendingFor(1).isBusy(ControlAction.pause),
      false,
    );
  });

  test(
    'rollback is surgical: one action\'s error does not wipe out another',
    () async {
      final fake = RecordingCommands();
      final c = _container(fake);
      final notifier = c.read(controlsProvider.notifier);

      // First a successful light (sticky), then a speed that will fail.
      await notifier.setLight(1, on: true);
      fake.error = const ApiException(AppErrorCode.badResponse);
      await notifier.setSpeed(1, 4);

      final st = c.read(controlsProvider).pendingFor(1);
      expect(st.light, true, reason: 'sticky light survives the speed error');
      expect(st.speedLevel, isNull, reason: 'speed rolled back');
    },
  );

  test(
    'a refusal by the server the app has left is not the new one\'s',
    () async {
      final fake = RecordingCommands()..gate = Completer<void>();
      final profile = SwitchableProfile.at('http://a.lan');
      final c = ProviderContainer(
        retry: neverRetry,
        overrides: [
          serverProfileProvider.overrideWith(() => profile),
          printerCommandsRepositoryProvider.overrideWithValue(fake),
        ],
      );
      addTearDown(c.dispose);
      c.listen(controlsProvider, (_, _) {});

      final sent = c.read(controlsProvider.notifier).pause(1);
      await pumpEventQueue();
      profile.moveTo('http://b.lan');
      c.read(controlsProvider);
      fake.error = const AuthException(AppErrorCode.forbidden);
      fake.gate!.complete();

      expect((await sent).isForbidden, isTrue);
      expect(
        c.read(controlsProvider).isRefused(ControlPermission.control),
        isFalse,
      );
    },
  );

  test('a slot\'s name goes to the server its filament went to', () async {
    final profile = SwitchableProfile.at('http://a.lan');
    final gate = Completer<void>();
    final sent = <String>[];
    final c = ProviderContainer(
      retry: neverRetry,
      overrides: [
        serverProfileProvider.overrideWith(() => profile),
        amsSlotConfigRepositoryProvider.overrideWith(
          (ref) => _SlotConfigs(
            ref.watch(serverProfileProvider)!.baseUrl,
            sent,
            gate.future,
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    c.listen(controlsProvider, (_, _) {});

    final done = c
        .read(controlsProvider.notifier)
        .configureSlot(
          1,
          amsId: 0,
          trayId: 2,
          configuration: const SlotConfiguration(
            trayInfoIdx: 'GFL99',
            trayType: 'PLA',
            traySubBrands: 'PLA Basic',
            trayColour: 'FFFFFFFF',
            nozzleTempMin: 190,
            nozzleTempMax: 230,
            nozzleDiameter: '0.4',
          ),
          preset: const AmsFilamentPreset(
            source: AmsPresetSource.cloud,
            id: 'GFSL99',
            name: 'PLA Basic',
          ),
        );
    await pumpEventQueue();
    profile.moveTo('http://b.lan');
    c.read(controlsProvider);
    gate.complete();
    await done;
    expect(sent, ['http://a.lan filament', 'http://a.lan name']);
  });

  test('an RFID refusal leaves the rest of the controls alone', () async {
    // The re-read has a permission of its own, so its 403 says nothing about
    // whether this key may drive the printer.
    final fake = RecordingCommands()
      ..error = const AuthException(AppErrorCode.forbidden);
    final c = _container(fake);

    final result = await c
        .read(controlsProvider.notifier)
        .refreshAmsSlot(1, amsId: 0, slotId: 2);

    expect(result.isForbidden, isTrue);
    final st = c.read(controlsProvider);
    expect(
      st.isRefused(ControlPermission.amsRfid),
      true,
      reason: 'the tag re-read itself stops being offered',
    );
    expect(
      st.isRefused(ControlPermission.control),
      false,
      reason: 'every other control is behind a different gate',
    );
    expect(st.pendingFor(1).isBusy(ControlAction.ams), false);
  });

  test('load and unload share one in-flight marker for the printer', () async {
    final fake = RecordingCommands()..gate = Completer<void>();
    final c = _container(fake);
    final notifier = c.read(controlsProvider.notifier);

    final loading = notifier.amsLoad(1, 6);
    await Future<void>.delayed(Duration.zero);
    expect(
      c.read(controlsProvider).pendingFor(1).isBusy(ControlAction.ams),
      true,
      reason: 'the whole slot sheet locks, not one button',
    );

    fake.gate!.complete();
    await loading;
    expect(
      c.read(controlsProvider).pendingFor(1).isBusy(ControlAction.ams),
      false,
    );
    expect(fake.calls, ['amsLoad:1:6:-']);
  });

  test(
    'after success the optimistic overwrite disappears after optimisticHold',
    () {
      fakeAsync((async) {
        final fake = RecordingCommands();
        final c = _container(fake);
        final notifier = c.read(controlsProvider.notifier);

        notifier.setLight(2, on: true);
        async.flushMicrotasks(); // resolve the repo future + success handling

        expect(c.read(controlsProvider).pendingFor(2).light, true);

        async.elapse(
          ControlsNotifier.optimisticHold + const Duration(seconds: 1),
        );
        expect(
          c.read(controlsProvider).pendingFor(2).light,
          isNull,
          reason: 'overwrite swept away after the timer',
        );
      });
    },
  );
}
