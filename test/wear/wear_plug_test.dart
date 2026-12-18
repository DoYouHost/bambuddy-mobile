import 'dart:async';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/server_version_service.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/models/smart_plug.dart';
import 'package:bambuddy_mobile/data/printer_commands_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:bambuddy_mobile/data/smart_plugs_repository.dart';
import 'package:bambuddy_mobile/data/watch_queue_gateway.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:bambuddy_mobile/wear/screens/wear_printer_control_screen.dart';
import 'package:bambuddy_mobile/wear/wear_providers.dart';
import 'package:bambuddy_mobile/wear/wear_transport.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:material_ui/material_ui.dart';

import '../contract/sent_writes.dart';
import '../helpers.dart';

WearFleet _fleet({
  String? state = 'IDLE',
  bool connected = true,
  bool stale = false,
}) => WearFleet(
  printers: [
    PrinterWithStatus(
      printer: const Printer(id: 7, name: 'X1C'),
      status: PrinterStatus(id: 7, connected: connected, state: state),
    ),
  ],
  queuePending: 0,
  stale: stale,
);

SmartPlugReading _reading({
  String state = 'ON',
  bool reachable = true,
  String type = 'tasmota',
  double? power,
}) => (
  plug: SmartPlug(id: 3, printerId: 7, plugType: type),
  status: SmartPlugStatus(
    state: state,
    reachable: reachable,
    energy: power == null ? null : SmartPlugEnergy(power: power),
  ),
);

final _button = find.widgetWithText(FilledButton, pl.controllerPower);

Future<void> _pump(
  WidgetTester tester,
  WearTransport transport, {
  bool animated = false,
  ServerProfileNotifier Function()? profile,
  ValueListenable<bool>? shown,
}) => pumpWear(
  tester,
  shown == null
      ? const WearPrinterControlScreen(printerId: 7)
      : ValueListenableBuilder(
          valueListenable: shown,
          builder: (_, visible, _) => visible
              ? const WearPrinterControlScreen(printerId: 7)
              : const SizedBox(),
        ),
  animated: animated,
  overrides: [
    profile == null
        ? noServerProfileOverride
        : serverProfileProvider.overrideWith(profile),
    wearTransportProvider.overrideWith((ref) {
      // As in the app: another server is another transport.
      ref.watch(serverProfileProvider);
      return HybridWearTransport(relay: transport);
    }),
    requirePlateClearProvider.overrideWithValue(const AsyncValue.data(true)),
  ],
);

Future<bool> _enabled(WidgetTester tester) async {
  await revealOnWatch(tester, _button);
  return tester.widget<FilledButton>(_button).onPressed != null;
}

/// Takes the screen down so the poll's and the plug's timers go with it.
Future<void> _leave(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
}

void main() {
  testWidgets('a printer without a plug has no power button', (tester) async {
    await _pump(tester, FakeWearTransport(fleet: _fleet()));

    expect(_button, findsNothing);
    await _leave(tester);
  });

  testWidgets('wakes an offline printer, after asking', (tester) async {
    // The server keeps a dropped printer's last job, which must not lock it.
    final transport = FakeWearTransport(
      fleet: _fleet(connected: false, state: 'RUNNING'),
    )..plug = _reading(state: 'OFF');
    await _pump(tester, transport);
    await revealOnWatch(tester, _button);

    await tester.tap(_button);
    await tester.pumpAndSettle();
    expect(find.textContaining(pl.smartPlugOnConfirmBody), findsOneWidget);
    expect(transport.commands, isEmpty);
    await tester.tap(find.byTooltip(pl.wearConfirm));
    await tester.pumpAndSettle();

    expect(transport.commands, ['setPlug:7:3:true']);
    // The server still reads OFF: the button shows what was just asked for.
    await revealOnWatch(tester, _button);
    expect(find.text(pl.smartPlugOn), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    expect(find.text(pl.smartPlugOff), findsOneWidget);
    await _leave(tester);
  });

  for (final dismiss in ['cancel', 'back']) {
    testWidgets('$dismiss on the question switches nothing', (tester) async {
      final transport = FakeWearTransport(fleet: _fleet())..plug = _reading();
      await _pump(tester, transport);
      await revealOnWatch(tester, _button);
      await tester.tap(_button);
      await tester.pumpAndSettle();
      expect(find.textContaining(pl.smartPlugOffConfirmBody), findsOneWidget);

      if (dismiss == 'cancel') {
        await tester.tap(find.byTooltip(pl.cancel));
      } else {
        await tester.binding.handlePopRoute();
      }
      await tester.pumpAndSettle();

      expect(transport.commands, isEmpty);
      await _leave(tester);
    });
  }

  testWidgets('the second line is the reading', (tester) async {
    await _pump(
      tester,
      FakeWearTransport(fleet: _fleet())..plug = _reading(power: 8.2),
    );

    expect(await _enabled(tester), isTrue);
    expect(
      find.text('${pl.smartPlugOn} · ${pl.powerWatts(8)}'),
      findsOneWidget,
    );
    await _leave(tester);
  });

  final locked = <String, (WearFleet, SmartPlugReading, String Function())>{
    'during a print': (
      _fleet(state: 'RUNNING'),
      _reading(),
      () => pl.widgetStatusPrinting,
    ),
    'during a paused print': (
      _fleet(state: 'PAUSE'),
      _reading(),
      () => pl.widgetStatusPrinting,
    ),
    'for a monitor-only plug': (
      _fleet(),
      _reading(type: 'mqtt'),
      () => pl.smartPlugMonitorOnly,
    ),
    'for an unreachable plug': (
      _fleet(),
      _reading(reachable: false),
      () => pl.smartPlugUnreachable,
    ),
    'on a cached frame': (
      _fleet(stale: true),
      _reading(),
      () => pl.smartPlugOn,
    ),
  };
  for (final MapEntry(:key, value: (fleet, reading, line)) in locked.entries) {
    testWidgets('is locked $key and says why', (tester) async {
      await _pump(
        tester,
        FakeWearTransport(fleet: fleet)..plug = reading,
        animated: true,
      );

      expect(await _enabled(tester), isFalse);
      expect(
        find.descendant(of: _button, matching: find.text(line())),
        findsOneWidget,
      );
      await _leave(tester);
    });
  }

  testWidgets('one 403 stops offering the switch', (tester) async {
    final transport = FakeWearTransport(fleet: _fleet())
      ..plug = _reading()
      ..plugError = WearRelayRemoteError(AppErrorCode.forbidden.name);
    await _pump(tester, transport);
    await revealOnWatch(tester, _button);
    await tester.tap(_button);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(pl.wearConfirm));
    await tester.pumpAndSettle();

    expect(find.text(pl.errForbidden), findsOneWidget);
    expect(await _enabled(tester), isFalse);
    expect(find.text(pl.ctrlForbidden), findsOneWidget);
    await _leave(tester);
  });

  testWidgets('an unanswered switch keeps the old state and stays on offer', (
    tester,
  ) async {
    final transport = FakeWearTransport(fleet: _fleet())
      ..plug = _reading()
      ..plugError = WearRelayTimeout();
    await _pump(tester, transport);
    await revealOnWatch(tester, _button);
    await tester.tap(_button);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(pl.wearConfirm));
    await tester.pumpAndSettle();

    expect(find.text(pl.wearPhoneNoResponse), findsOneWidget);
    expect(await _enabled(tester), isTrue);
    expect(find.text(pl.smartPlugOn), findsOneWidget);
    await _leave(tester);
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('fits at $scale text with the longest reason', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final transport = FakeWearTransport(fleet: _fleet())
        ..plug = _reading()
        ..plugError = WearRelayRemoteError(AppErrorCode.forbidden.name);
      await _pump(tester, transport);
      await tapOnWatch(tester, _button);
      await tester.pumpAndSettle();
      // The dialog's own list, not the screen under it: at large text the
      // answers start below its fold.
      await tester.scrollUntilVisible(
        find.byTooltip(pl.wearConfirm),
        40,
        scrollable: find.byType(Scrollable).last,
      );
      await tapOnWatch(tester, find.byTooltip(pl.wearConfirm));
      await tester.pumpAndSettle();
      await revealOnWatch(tester, _button);

      expect(tester.takeException(), isNull);
      expect(tester.getSize(_button).height, greaterThanOrEqualTo(48));
      await _leave(tester);
    });
  }

  testWidgets('a print that starts while the question is up keeps the power', (
    tester,
  ) async {
    final transport = _HeldTransport()..plug = _reading();
    await _pump(tester, transport, animated: true);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(WearPrinterControlScreen)),
    );
    await revealOnWatch(tester, _button);
    await tester.tap(_button);
    await tester.pumpAndSettle();

    transport.live = _fleet(state: 'RUNNING');
    await container.read(wearFleetProvider.notifier).refresh();
    await settle(tester);
    await tester.tap(find.byTooltip(pl.wearConfirm));
    await settle(tester);

    expect(transport.commands, isEmpty);
    expect(find.text(pl.smartPlugCantPowerOff), findsOneWidget);
    await _leave(tester);
  });

  testWidgets('a 403 that arrives after leaving the screen and the server '
      'does not lock the new one', (tester) async {
    final profile = _SwitchableProfile();
    final transport = _HeldTransport();
    final shown = ValueNotifier(true);
    addTearDown(shown.dispose);
    await _pump(tester, transport, profile: () => profile, shown: shown);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(WearPrinterControlScreen)),
    );
    final command = transport.holdSwitch = Completer<void>();
    final done = container
        .read(wearPlugProvider(7).notifier)
        .switchPlug(3, on: true)
        .catchError((Object _) {});
    await tester.pump();
    final lock = container.listen(wearPlugForbiddenProvider, (_, _) {});
    shown.value = false;
    await tester.pumpAndSettle();

    profile.moveTo('http://other.test');
    await tester.pump();
    command.completeError(WearRelayRemoteError(AppErrorCode.forbidden.name));
    await done;
    await tester.pump();

    expect(lock.read(), isFalse);
    await tester.pump(const Duration(seconds: 10));
  });

  group('an answer that arrives late', () {
    Future<(ProviderContainer, _HeldTransport)> start(
      WidgetTester tester, [
      _SwitchableProfile? profile,
    ]) async {
      final transport = _HeldTransport();
      await _pump(
        tester,
        transport,
        profile: profile == null ? null : () => profile,
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(WearPrinterControlScreen)),
      );
      return (container, transport);
    }

    testWidgets('a read from before the switch cannot undo it', (tester) async {
      final (container, transport) = await start(tester);
      final notifier = container.read(wearPlugProvider(7).notifier);
      final slow = transport.holdRead = Completer<SmartPlugReading>();
      unawaited(notifier.refresh());
      await tester.pump();
      transport.holdRead = null;
      transport.plug = _reading(state: 'ON');

      await notifier.switchPlug(3, on: true);
      await tester.pump();
      slow.complete(_reading(state: 'OFF'));
      await tester.pump(const Duration(seconds: 9));

      expect(container.read(wearPlugProvider(7))!.isOn, isTrue);
      await _leave(tester);
    });

    for (final refused in [false, true]) {
      testWidgets('a ${refused ? '403' : 'success'} for the previous server '
          'leaves the new one alone', (tester) async {
        final profile = _SwitchableProfile();
        final (container, transport) = await start(tester, profile);
        final command = transport.holdSwitch = Completer<void>();
        final done = container
            .read(wearPlugProvider(7).notifier)
            .switchPlug(3, on: true)
            .catchError((Object _) {});
        await tester.pump();

        profile.moveTo('http://other.test');
        await tester.pumpAndSettle();
        refused
            ? command.completeError(
                WearRelayRemoteError(AppErrorCode.forbidden.name),
              )
            : command.complete();
        await done;
        await tester.pump();

        expect(container.read(wearPlugForbiddenProvider), isFalse);
        expect(container.read(wearPlugProvider(7))!.wanted, isNull);
        await _leave(tester);
      });
    }

    testWidgets('a confirm for a plug that has left the screen sends nothing', (
      tester,
    ) async {
      final (container, transport) = await start(tester);
      await revealOnWatch(tester, _button);
      await tester.tap(_button);
      await tester.pumpAndSettle();
      // Unassigned on the server while the question was up.
      transport.plug = null;
      await container.read(wearPlugProvider(7).notifier).refresh();
      await tester.pump();

      await tester.tap(find.byTooltip(pl.wearConfirm));
      await tester.pumpAndSettle();

      expect(transport.commands, isEmpty);
      expect(tester.takeException(), isNull);
      await _leave(tester);
    });
  });

  testWidgets('a tap on the watch sends what the server is tested with', (
    tester,
  ) async {
    final dio = testDio();
    mockServer(dio)
      ..onGet(
        '/api/v1/smart-plugs/',
        (s) => s.reply(200, [
          {'id': 3, 'printer_id': 7, 'plug_type': 'rest'},
        ]),
      )
      ..onGet(
        '/api/v1/smart-plugs/3/status',
        (s) => s.reply(200, {'state': 'ON', 'reachable': true}),
      )
      ..onPost(
        '/api/v1/smart-plugs/3/control',
        (s) => s.reply(200, {'success': true}),
        data: Matchers.any,
      );
    final log = captureRequests(dio);
    final rest = RestTransport(
      printers: _OnePrinter(),
      commands: PrinterCommandsRepository(dio),
      queue: QueueRepository(dio),
      serverVersion: ServerVersionService(dio),
      plugs: SmartPlugsRepository(dio),
      queueGateway: WatchQueueGateway(dio, authMode: () => null),
    );
    await _pump(tester, rest);
    await revealOnWatch(tester, _button);
    await tester.tap(_button);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(pl.wearConfirm));
    await tester.pumpAndSettle();

    expectSentAsRecorded('wear_plug_off', writesOf(log.requests));
    await _leave(tester);
  });
}

/// A plug whose read and switch can be left unanswered.
class _HeldTransport extends FakeWearTransport {
  _HeldTransport() : super(fleet: _fleet()) {
    plug = _reading(state: 'OFF');
  }

  /// What the next poll answers, when it differs from the first.
  WearFleet? live;

  @override
  Future<WearFleet> getFleet() async => live ?? await super.getFleet();

  Completer<SmartPlugReading>? holdRead;
  Completer<void>? holdSwitch;

  @override
  Future<SmartPlugReading?> getPlug(int printerId) =>
      holdRead?.future ?? super.getPlug(printerId);

  @override
  Future<void> setPlug(int printerId, int plugId, {required bool on}) async {
    await super.setPlug(printerId, plugId, on: on);
    await holdSwitch?.future;
  }
}

class _SwitchableProfile extends ServerProfileNotifier {
  @override
  ServerProfile? build() => null;

  void moveTo(String url) =>
      state = ServerProfile(baseUrl: url, authMode: AuthMode.none);
}

class _OnePrinter extends PrintersRepository {
  _OnePrinter() : super(testDio());

  @override
  Future<List<PrinterWithStatus>> fetchAll() async => _fleet().printers;
}
