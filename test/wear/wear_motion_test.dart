import 'dart:async';

import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/wear/screens/wear_home.dart';
import 'package:bambuddy_mobile/wear/wear_fleet_cache.dart';
import 'package:bambuddy_mobile/wear/screens/wear_printer_control_screen.dart';
import 'package:bambuddy_mobile/wear/wear_providers.dart';
import 'package:bambuddy_mobile/wear/widgets/wear_spinner.dart'
    show WearBusyVeil;
import 'package:bambuddy_mobile/wear/wear_transport.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dash_kit/dash_kit.dart' show DashRiseIn;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../features/controller/controller_harness.dart'
    show rolling, rollingChars;
import '../helpers.dart';

/// What the watch does when the phone relays a new reading: the bar glides, the
/// digits that changed roll, and none of it where the system turned animations
/// off. The poll is driven by hand (`refresh`), so a test is one reading at a
/// time.

/// A transport whose answer a test changes between polls.
class _Moving implements WearTransport {
  _Moving(this.fleet);

  WearFleet fleet;

  /// Holds the answer back until a test completes it: the screen waits on its
  /// spinner, then the data lands in the frame the test chooses.
  Completer<void>? gate;

  @override
  Future<WearFleet> getFleet() async {
    await gate?.future;
    return fleet;
  }

  @override
  Future<Never?> getPlug(int printerId) async => null;

  /// Holds a command until a test lets it through, and counts the ones sent.
  Completer<void>? commandGate;
  int pauses = 0;

  @override
  Future<void> pause(int printerId) async {
    pauses++;
    await commandGate?.future;
    fleet = _printing(42, state: 'PAUSE');
  }

  @override
  Future<void> resume(int printerId) async {
    await commandGate?.future;
    fleet = _printing(42);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not this test\'s');
}

WearFleet _printing(
  double progress, {
  String state = 'RUNNING',
  int minutes = 12,
}) => WearFleet(
  printers: [
    PrinterWithStatus(
      printer: const Printer(id: 7, name: 'X2D-3DP'),
      status: PrinterStatus(
        id: 7,
        connected: true,
        state: state,
        progress: progress,
        remainingTime: minutes,
        layerNum: 12,
        totalLayers: 80,
      ),
    ),
  ],
  queuePending: 0,
);

WearFleet _preparing() => WearFleet(
  printers: [
    PrinterWithStatus(
      printer: const Printer(id: 7, name: 'X2D-3DP'),
      status: const PrinterStatus(
        id: 7,
        connected: true,
        state: 'RUNNING',
        stgCurName: 'Auto bed leveling',
      ),
    ),
  ],
  queuePending: 0,
);

/// A cache already holding last run's fleet, as the cold start finds it.
class _Cached implements WearFleetCache {
  _Cached(this._fleet);

  final WearFleet _fleet;

  @override
  WearFleet? load(ServerProfile? profile) => _fleet;

  @override
  Future<void> save(WearFleet fleet, ServerProfile? profile) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not this test\'s');
}

WearFleet _fleetOf(int count, {bool stale = false}) => WearFleet(
  stale: stale,
  printers: [
    for (var i = 0; i < count; i++)
      PrinterWithStatus(
        printer: Printer(id: 10 + i, name: 'Printer $i'),
        status: PrinterStatus(id: 10 + i, connected: true, state: 'IDLE'),
      ),
  ],
  queuePending: 0,
);

void main() {
  late _Moving transport;

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    double progress = 42,
    bool reduceMotion = false,
  }) async {
    if (reduceMotion) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }
    transport = _Moving(_printing(progress));
    return pumpWear(
      tester,
      const WearPrinterControlScreen(printerId: 7),
      overrides: [
        noServerProfileOverride,
        wearTransportProvider.overrideWith(
          (ref) => HybridWearTransport(relay: transport),
        ),
      ],
    );
  }

  /// The next reading arrives, as one poll of the phone delivers it.
  Future<void> reading(
    WidgetTester tester,
    ProviderContainer container,
    WearFleet fleet,
  ) async {
    transport.fleet = fleet;
    await container.read(wearFleetProvider.notifier).refresh();
    await tester.pump();
  }

  double barValue(WidgetTester tester) => tester
      .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
      .value!;

  group('the progress of a print', () {
    testWidgets('glides to a new reading and settles on it', (tester) async {
      final container = await pump(tester, progress: 42);
      expect(barValue(tester), closeTo(0.42, 1e-9));

      await reading(tester, container, _printing(60));
      await tester.pump(const Duration(milliseconds: 100));

      final mid = barValue(tester);
      expect(mid, greaterThan(0.42), reason: 'moving');
      expect(mid, lessThan(0.60), reason: 'not there at 100 ms');
      await tester.pumpAndSettle();
      expect(barValue(tester), closeTo(0.60, 1e-9));
    });

    testWidgets('rolls only the digits that changed', (tester) async {
      final container = await pump(tester, progress: 42);
      expect(rolling(tester), isFalse, reason: 'the first frame stands still');

      await reading(tester, container, _printing(43));
      await tester.pump(const Duration(milliseconds: 100));
      expect(rollingChars(tester).values.single, '3');

      await tester.pumpAndSettle();
      expect(rolling(tester), isFalse);
      expect(find.textContaining('43%'), findsOneWidget);
    });

    testWidgets('does not roll the percentage when the time left changes '
        'length', (tester) async {
      final container = await pump(tester, progress: 42);

      await reading(tester, container, _printing(42, minutes: 5));
      await tester.pump(const Duration(milliseconds: 100));

      // 12 to 5 minutes is one character shorter: only the time moves.
      expect(rollingChars(tester).values.single, '5');
      await tester.pumpAndSettle();
      expect(find.textContaining('42%'), findsOneWidget);
    });

    testWidgets('does not roll the layers into the time left when that goes', (
      tester,
    ) async {
      final container = await pump(tester, progress: 42);

      // The last minutes of a print: the server stops naming a time left.
      await reading(tester, container, _printing(42, minutes: 0));
      await tester.pump(const Duration(milliseconds: 100));

      expect(rolling(tester), isFalse);
      expect(find.text('L 12/80'), findsOneWidget);
    });

    testWidgets('is read as one line, without the dots', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, progress: 42);

      final label = tester.getSemantics(find.text('42%')).label;
      expect(
        label,
        allOf(contains('42%'), contains('12'), contains('L 12/80')),
      );
      expect(label, isNot(contains('·')));
      handle.dispose();
    });

    testWidgets('glides to the first percentage after a named stage', (
      tester,
    ) async {
      final container = await pump(tester, progress: 0);
      await reading(tester, container, _preparing());
      // An indeterminate bar never stops animating: `settle`, not `pumpAndSettle`.
      await settle(tester);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        isNull,
        reason: 'indeterminate while the stage is named',
      );

      await reading(tester, container, _printing(40));
      await tester.pump(const Duration(milliseconds: 100));

      final mid = barValue(tester);
      expect(mid, greaterThan(0), reason: 'moving');
      expect(mid, lessThan(0.40), reason: 'not a jump to the new value');
      await tester.pumpAndSettle();
      expect(barValue(tester), closeTo(0.40, 1e-9));
    });

    testWidgets('does none of it where animations are off', (tester) async {
      final container = await pump(tester, progress: 42, reduceMotion: true);

      await reading(tester, container, _printing(60));
      await tester.pump();

      expect(barValue(tester), closeTo(0.60, 1e-9));
      expect(rolling(tester), isFalse);
      expect(find.textContaining('60%'), findsOneWidget);
    });
  });

  group('the printer list', () {
    /// The home screen up to the data: the spinner shows until [open] runs.
    Future<(ProviderContainer, void Function())> pumpList(
      WidgetTester tester, {
      int printers = 3,
      bool reduceMotion = false,
    }) async {
      if (reduceMotion) {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
      }
      transport = _Moving(_fleetOf(printers))..gate = Completer<void>();
      final container = await pumpWear(
        tester,
        const WearHome(),
        animated: true,
        overrides: [
          noServerProfileOverride,
          wearTransportProvider.overrideWith(
            (ref) => HybridWearTransport(relay: transport),
          ),
        ],
      );
      return (container, transport.gate!.complete);
    }

    /// The opacity a row rises at: 1 once nothing is fading it.
    double rowOpacity(WidgetTester tester, int row) {
      final fade = find.descendant(
        of: find.byType(DashRiseIn).at(row),
        matching: find.byType(Opacity),
      );
      return fade.evaluate().isEmpty
          ? 1
          : tester.widget<Opacity>(fade.first).opacity;
    }

    testWidgets('rises in one row after another, once', (tester) async {
      final (_, open) = await pumpList(tester);
      open();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final first = rowOpacity(tester, 0);
      final second = rowOpacity(tester, 1);
      final third = rowOpacity(tester, 2);
      expect(first, inExclusiveRange(0, 1), reason: 'on its way');
      expect(second, lessThan(first), reason: 'a step behind');
      expect(third, lessThan(second), reason: 'and another');

      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        expect(rowOpacity(tester, i), 1);
      }
    });

    testWidgets('a printer that arrives after the first screenful is just '
        'there', (tester) async {
      final (container, open) = await pumpList(tester, printers: 2);
      open();
      await tester.pumpAndSettle();
      // The window is a second long; the settle above ran past it.
      await tester.pump(const Duration(seconds: 2));

      await reading(tester, container, _fleetOf(3));
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(DashRiseIn), findsNWidgets(3));
      expect(rowOpacity(tester, 2), 1);
    });

    testWidgets('does not rise where animations are off', (tester) async {
      final (_, open) = await pumpList(tester, reduceMotion: true);
      open();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(rowOpacity(tester, 0), 1);
      expect(rowOpacity(tester, 2), 1);
    });

    testWidgets('a row tapped while rising still opens its printer', (
      tester,
    ) async {
      final (_, open) = await pumpList(tester, printers: 2);
      open();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(rowOpacity(tester, 0), lessThan(1), reason: 'mid-rise');

      await tester.tap(find.text('Printer 0'));
      await tester.pumpAndSettle();

      expect(find.byType(WearPrinterControlScreen), findsOneWidget);
    });

    testWidgets('does not start over when the live answer replaces the cached '
        'frame', (tester) async {
      // A cold start paints last run's printers at once, dimmed; the phone's
      // answer takes the dimming off, which rebuilds the list under a new
      // parent, inside the entrance window.
      transport = _Moving(_fleetOf(3))..gate = Completer<void>();
      final show = ValueNotifier(false);
      addTearDown(show.dispose);
      await pumpWear(
        tester,
        ValueListenableBuilder<bool>(
          valueListenable: show,
          builder: (_, on, _) => on ? const WearHome() : const SizedBox(),
        ),
        overrides: [
          fakeServerProfileOverride(),
          wearFleetCacheProvider.overrideWithValue(
            _Cached(_fleetOf(3, stale: true)),
          ),
          wearTransportProvider.overrideWithValue(
            HybridWearTransport.restOnly(transport),
          ),
        ],
      );
      show.value = true;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 250));
      final before = rowOpacity(tester, 0);
      expect(before, inExclusiveRange(0, 1), reason: 'the cached frame rises');

      transport.gate!.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));

      expect(
        rowOpacity(tester, 0),
        greaterThanOrEqualTo(before),
        reason: 'carried on, not played again from nothing',
      );
    });
  });

  group('a command on the control screen', () {
    Future<ProviderContainer> pumpControl(
      WidgetTester tester, {
      bool reduceMotion = false,
    }) async {
      final container = await pump(tester, reduceMotion: reduceMotion);
      transport.commandGate = Completer<void>();
      return container;
    }

    bool veilIgnoresTaps(WidgetTester tester) => tester
        .widget<IgnorePointer>(
          find.descendant(
            of: find.byType(WearBusyVeil),
            matching: find.byType(IgnorePointer),
          ),
        )
        .ignoring;

    Future<void> tapPause(WidgetTester tester) async {
      await tester.tap(find.text(pl.ctrlPause));
      await tester.pump();
    }

    testWidgets('the veil is there at once and fades out when it is over', (
      tester,
    ) async {
      await pumpControl(tester);
      await tapPause(tester);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(veilIgnoresTaps(tester), isFalse, reason: 'guarding the screen');

      transport.commandGate!.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.byType(CircularProgressIndicator),
        findsOneWidget,
        reason: 'still fading',
      );
      expect(veilIgnoresTaps(tester), isTrue, reason: 'no longer a guard');

      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('a command sent while the veil is leaving takes it over, not a '
        'second one beside it', (tester) async {
      await pumpControl(tester);
      await tapPause(tester);
      transport.commandGate!.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      transport.commandGate = Completer<void>();
      await tester.tap(find.text(pl.ctrlResume));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(veilIgnoresTaps(tester), isFalse, reason: 'guarding again');
      transport.commandGate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('Pause crosses over into Resume', (tester) async {
      await pumpControl(tester);
      await tapPause(tester);
      transport.commandGate!.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text(pl.ctrlPause), findsOneWidget, reason: 'on its way out');
      expect(find.text(pl.ctrlResume), findsOneWidget, reason: 'and in');

      await tester.pumpAndSettle();
      expect(find.text(pl.ctrlPause), findsNothing);
      expect(find.text(pl.ctrlResume), findsOneWidget);
    });

    testWidgets('a second tap while the command is out sends nothing', (
      tester,
    ) async {
      await pumpControl(tester);
      await tapPause(tester);
      await tester.tap(find.text(pl.ctrlPause), warnIfMissed: false);
      await tester.pump();

      expect(transport.pauses, 1);
      transport.commandGate!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('does neither where animations are off', (tester) async {
      await pumpControl(tester, reduceMotion: true);
      await tapPause(tester);
      transport.commandGate!.complete();
      await tester.pump();
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text(pl.ctrlPause), findsNothing);
      expect(find.text(pl.ctrlResume), findsOneWidget);
    });
  });
}
