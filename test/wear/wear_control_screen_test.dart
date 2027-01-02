import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:bambuddy_mobile/wear/screens/wear_printer_control_screen.dart';
import 'package:bambuddy_mobile/wear/wear_providers.dart';
import 'package:bambuddy_mobile/wear/wear_theme.dart';
import 'package:bambuddy_mobile/wear/wear_transport.dart';
import 'package:bambuddy_mobile/wear/widgets/wear_header.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// Records the acknowledgement, and can answer it the way a pre-#2864 server
/// did — through the relay, which forwards the server's words without their
/// status code.
class _PlateTransport implements WearTransport {
  @override
  Future<Never?> getPlug(int printerId) async => null;

  _PlateTransport(this.fleet, {this.error});

  final WearFleet fleet;
  final Object? error;
  int acks = 0;

  @override
  Future<WearFleet> getFleet() async => fleet;

  @override
  Future<void> clearPlate(int printerId) async {
    acks++;
    if (error != null) throw error!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not this test\'s');
}

/// An idle printer with a plate to free and nothing queued behind it: the one
/// state that puts a real button and a placeholder in the same column.
WearFleet _idle({String name = 'X2D-3DP'}) => WearFleet(
  printers: [
    PrinterWithStatus(
      printer: Printer(id: 7, name: name),
      status: const PrinterStatus(
        id: 7,
        connected: true,
        state: 'IDLE',
        awaitingPlateClear: true,
      ),
    ),
  ],
  queuePending: 0,
);

/// The same printer with its power cut — how every print ends with Auto Power
/// Off, and the state the acknowledgement has to survive.
WearFleet _offlineAwaiting() => WearFleet(
  printers: [
    PrinterWithStatus(
      printer: const Printer(id: 7, name: 'X2D-3DP'),
      status: const PrinterStatus(
        id: 7,
        connected: false,
        awaitingPlateClear: true,
      ),
    ),
  ],
  queuePending: 0,
);

/// A printer that is printing, or still preparing when [progress] is zero.
WearFleet _running({
  double progress = 0,
  String? stage,
  int? layer,
  int? total,
}) => WearFleet(
  printers: [
    PrinterWithStatus(
      printer: const Printer(id: 7, name: 'X2D-3DP'),
      status: PrinterStatus(
        id: 7,
        connected: true,
        state: 'RUNNING',
        progress: progress,
        remainingTime: 12,
        layerNum: layer,
        totalLayers: total,
        stgCurName: stage,
      ),
    ),
  ],
  queuePending: 0,
);

Future<void> _pump(
  WidgetTester tester,
  WearFleet fleet, {
  Size face = wearFaceSmall,
  WearTransport? transport,
  bool animated = false,
}) => pumpWear(
  tester,
  const WearPrinterControlScreen(printerId: 7),
  face: face,
  animated: animated,
  overrides: [
    noServerProfileOverride,
    wearTransportProvider.overrideWith(
      (ref) => HybridWearTransport(
        relay: transport ?? FakeWearTransport(fleet: fleet),
      ),
    ),
    requirePlateClearProvider.overrideWithValue(AsyncValue.data(true)),
  ],
);

void main() {
  testWidgets('a print with layers says which', (tester) async {
    await _pump(tester, _running(progress: 40, layer: 12, total: 80));
    expect(find.textContaining('L 12/80'), findsOneWidget);
  });

  testWidgets('a print that reads no layers says no L 0/0', (tester) async {
    await _pump(tester, _running(progress: 40, layer: 0, total: 0));
    expect(find.textContaining('L 0/0'), findsNothing);
    expect(find.textContaining('40%'), findsOneWidget);
  });

  for (final face in [wearFaceSmall, wearFaceLarge]) {
    testWidgets('a printer that has gone says so on the glass of a '
        '${face.width.toInt()} px face', (tester) async {
      await _pump(tester, const WearFleet(printers: []), face: face);

      // The screen's one state that never reaches `WearScrollView`, and so the
      // one that has to ask for the round-safe rectangle by hand.
      expectOnGlass(tester, find.text(pl.wearPrinterUnavailable));
    });
  }

  testWidgets('a placeholder is the size of the buttons it stands among', (
    tester,
  ) async {
    await _pump(tester, _idle());

    // "Nothing queued" is not a button you may press, and it is a disabled
    // FilledButton for exactly that reason: it used to be a hand-built pill
    // repeating the theme's height, radius and text style, which is three
    // numbers that drift the day the button theme moves.
    final placeholder = find.widgetWithText(FilledButton, pl.queueEmpty);
    final button = find.widgetWithText(FilledButton, pl.wearClearPlate);
    await revealOnWatch(tester, placeholder);

    expect(tester.widget<FilledButton>(placeholder).onPressed, isNull);
    expect(tester.getSize(placeholder).height, tester.getSize(button).height);
  });

  group('the plate-clear gate on an unreachable printer', () {
    final ack = find.widgetWithText(FilledButton, pl.wearClearPlate);

    testWidgets('is offered on the watch too, and acknowledged from it', (
      tester,
    ) async {
      final transport = _PlateTransport(_offlineAwaiting());
      await _pump(tester, _offlineAwaiting(), transport: transport);
      await revealOnWatch(tester, ack);

      await tester.tap(ack);
      await tester.pumpAndSettle();

      expect(transport.acks, 1);
      expect(find.text(pl.wearPlateCleared), findsOneWidget);
    });

    for (final (name, error, shows) in [
      (
        'a refusal the server explained is quoted as it wrote it',
        WearRelayRemoteError(
          'badResponse',
          reason: 'Printer is not awaiting plate-clear acknowledgment',
        ),
        'Printer is not awaiting plate-clear acknowledgment',
      ),
      (
        'one padded with blanks is trimmed first',
        WearRelayRemoteError('badResponse', reason: '  Printer busy  '),
        'Printer busy',
      ),
      (
        'a long one is cut to what a toast holds',
        WearRelayRemoteError('badResponse', reason: 'x' * 150),
        '${'x' * wearToastMaxChars}…',
      ),
    ]) {
      testWidgets(name, (tester) async {
        final transport = _PlateTransport(_offlineAwaiting(), error: error);
        await _pump(tester, _offlineAwaiting(), transport: transport);
        await revealOnWatch(tester, ack);

        await tester.tap(ack);
        await tester.pumpAndSettle();

        expect(find.text(shows), findsOneWidget);
        expect(find.text(pl.ctrlFailed), findsNothing);
      });
    }

    for (final (name, error) in [
      ('a 400 the server did not explain', WearRelayRemoteError('badResponse')),
      ('a blank one', WearRelayRemoteError('badResponse', reason: '   ')),
      (
        'a reason that is not a refusal (unreachable)',
        WearRelayRemoteError(
          'serverUnreachable',
          reason: 'Connecting timed out',
        ),
      ),
      (
        'a reason that is not a refusal (a dropped connection)',
        WearRelayRemoteError('connectionError', reason: 'Connecting timed out'),
      ),
    ]) {
      testWidgets('$name keeps the watch\'s own words', (tester) async {
        final transport = _PlateTransport(_offlineAwaiting(), error: error);
        await _pump(tester, _offlineAwaiting(), transport: transport);
        await revealOnWatch(tester, ack);

        await tester.tap(ack);
        await tester.pumpAndSettle();

        expect(find.text(pl.ctrlFailed), findsOneWidget);
        expect(find.textContaining('timed out'), findsNothing);
      });
    }

    testWidgets('an old server\'s refusal is worded for the wrist, and the '
        'button stands down', (tester) async {
      // Relayed, so the status code is gone and the words are all there is —
      // which is why the classification is written against them.
      final transport = _PlateTransport(
        _offlineAwaiting(),
        error: WearRelayRemoteError(
          'badResponse',
          reason: 'Printer not connected',
        ),
      );
      await _pump(tester, _offlineAwaiting(), transport: transport);
      await revealOnWatch(tester, ack);

      await tester.tap(ack);
      await tester.pumpAndSettle();

      expect(find.text(pl.wearPlateNeedsOnline), findsOneWidget);
      expect(ack, findsNothing);
    });
  });

  group('the progress line', () {
    LinearProgressIndicator bar(WidgetTester tester) =>
        tester.widget(find.byType(LinearProgressIndicator));

    testWidgets('names the preparation stage instead of a stalled 0%, as the '
        'phone card does', (tester) async {
      await _pump(
        tester,
        _running(stage: ' Auto bed leveling '),
        animated: true,
      );

      expect(find.textContaining('Auto bed leveling'), findsOneWidget);
      expect(find.textContaining('0%'), findsNothing);
      expect(
        bar(tester).value,
        isNull,
        reason: 'indeterminate while preparing',
      );
    });

    testWidgets('shows the percentage once the print has progress', (
      tester,
    ) async {
      await _pump(tester, _running(progress: 42, stage: 'Printing'));

      expect(find.textContaining('42%'), findsOneWidget);
      expect(find.textContaining('Printing'), findsNothing);
      expect(bar(tester).value, closeTo(0.42, 1e-9));
    });

    testWidgets('keeps the percentage when the server names no stage', (
      tester,
    ) async {
      await _pump(tester, _running());

      expect(find.textContaining('0%'), findsOneWidget);
      expect(bar(tester).value, 0);
    });
  });

  testWidgets('a printer name too long for the face is cut, not wrapped', (
    tester,
  ) async {
    await _pump(
      tester,
      _idle(name: 'Bambu Lab X1 Carbon w warsztacie na dole'),
    );

    final header = find.byType(WearHeader);
    final line = find.descendant(of: header, matching: find.byType(Text));
    expect(tester.widget<Text>(line).maxLines, 1);
    // The line, not the header's box: the box includes the title's 7.3% side
    // margin, which is there so the line inside it stays on the glass.
    expectOnGlass(tester, line);
  });
}
