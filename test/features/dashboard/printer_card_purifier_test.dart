import 'dart:async';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/air_purifier.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/settings/printer_card_layout.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/data/printer_commands_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/controls_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/widgets/printer_card.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:material_ui/material_ui.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';

const _purifier = AirPurifierState(
  mode: 'auto',
  pm25: 12,
  fanRpm: 1800,
  filterUsed: 180,
  filterLife: 720,
  filterUsedPercent: 25,
);

PrinterStatus _status(AirPurifierState? purifier) => PrinterStatus(
  id: 2,
  name: 'P3C',
  model: 'P3C',
  connected: true,
  state: 'IDLE',
  temperatures: const {'nozzle': 28, 'bed': 26},
  airPurifier: purifier,
);

const _pm12 = 'PM2.5\u00a012\u00a0µg/m³';

void main() {
  late RecordingCommands commands;
  late FixedStatuses statuses;
  setUp(() => commands = RecordingCommands());

  final entry = byLogId('printer.air_purifier');
  Finder chip(String label) => find.descendant(
    of: byLogId('air_purifier.mode'),
    matching: find.text(label),
  );

  Future<void> pump(
    WidgetTester tester, {
    AirPurifierState? purifier = _purifier,
    PrinterCardLayout layout = PrinterCardLayout.standard,
    double scale = 1,
    bool refused = false,
    PrinterCommandsRepository? repo,
  }) async {
    tester.view.physicalSize = const Size(360, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final status = _status(purifier);
    statuses = FixedStatuses({2: status});
    await pumpPhone(
      tester,
      Scaffold(
        body: SingleChildScrollView(
          child: PrinterCard(
            item: PrinterWithStatus(
              printer: const Printer(id: 2, name: 'P3C'),
              status: status,
            ),
          ),
        ),
      ),
      builder: textScaled(scale),
      overrides: layerOverrides(
        [
          fakeServerProfileOverride(),
          mediaAuthOverride(),
          ...inertPrinterCardOverrides,
        ],
        [
          printerCardLayoutOverride(layout),
          printerCommandsRepositoryProvider.overrideWithValue(repo ?? commands),
          printerStatusesProvider.overrideWith(() => statuses),
          if (refused)
            controlRefusedProvider(
              ControlPermission.control,
            ).overrideWithValue(true),
        ],
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester) async {
    await tester.tap(entry);
    await tester.pumpAndSettle();
  }

  for (final layout in PrinterCardLayout.values) {
    testWidgets('${layout.name}: the entry says mode and PM2.5 and opens the '
        'readings', (tester) async {
      await pump(tester, layout: layout);

      const line = 'Auto · $_pm12';
      expect(
        layout == PrinterCardLayout.standard
            ? find.text(line)
            : find.byTooltip('${pl.airPurifier}: $line'),
        findsOneWidget,
      );
      await open(tester);
      expect(find.text('12\u00a0µg/m³'), findsOneWidget);
      expect(
        find.text(pl.airPurifierFanRpm('1800').replaceAll(' ', '\u00a0')),
        findsOneWidget,
      );
      expect(find.text('25%'), findsOneWidget);
    });

    testWidgets('${layout.name}: no purifier or an older server, no entry', (
      tester,
    ) async {
      await pump(tester, layout: layout, purifier: null);
      expect(entry, findsNothing);
    });

    for (final scale in testTextScales) {
      testWidgets('${layout.name} at $scale: the card and the sheet fit', (
        tester,
      ) async {
        await pump(tester, layout: layout, scale: scale);
        await open(tester);
        expect(tester.takeException(), isNull);
        expect(chip(pl.airPurifierModeStandard), findsOneWidget);
      });
    }
  }

  testWidgets('a purifier that has reported nothing yet shows dashes and no '
      'filter row', (tester) async {
    await pump(tester, purifier: const AirPurifierState());

    expect(find.text('—'), findsOneWidget);
    await open(tester);
    // The row's, the reading's and the fan's.
    expect(find.text('—'), findsNWidgets(3));
    expect(find.text(pl.airPurifierFilterUsed), findsNothing);
  });

  testWidgets('dirty air is written in its warning colour', (tester) async {
    await pump(
      tester,
      purifier: const AirPurifierState(mode: 'off', pm25: 101),
    );
    await open(tester);

    final value = tester.widget<Text>(find.text('101\u00a0µg/m³'));
    final t = DashTokens.of(tester.element(find.text('101\u00a0µg/m³')));
    expect(value.style!.color, t.dangerInk);
  });

  testWidgets('a mode goes to the printer once and closes the sheet; the card '
      'says it before the next report', (tester) async {
    final held = Completer<void>();
    commands.holds['airPurifier'] = held;
    await pump(tester);
    await open(tester);

    await tester.tap(chip(pl.airPurifierModeSilent));
    await tester.pump();
    // Both the same chip and another one, while the first is on its way.
    await tester.tap(chip(pl.airPurifierModeSilent));
    await tester.tap(chip(pl.airPurifierModeMax));
    await tester.pump();
    expect(commands.calls, ['airPurifier:2:silent']);

    held.complete();
    await tester.pumpAndSettle();
    expect(chip(pl.airPurifierModeSilent), findsNothing);
    expect(find.text('${pl.airPurifierModeSilent} · $_pm12'), findsOneWidget);
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('a refused mode keeps the sheet open and says why', (
    tester,
  ) async {
    commands.error = const ApiException(
      AppErrorCode.badResponse,
      statusCode: 400,
      detail: 'No air purifier attached',
    );
    await pump(tester);
    await open(tester);

    await tester.tap(chip(pl.airPurifierModeOff));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(chip(pl.airPurifierModeOff), findsOneWidget);
    expect(find.text('Auto · $_pm12'), findsOneWidget);
  });

  testWidgets('dismissed just before the answer, only the sheet goes', (
    tester,
  ) async {
    final held = commands.gate = Completer<void>();
    await pump(tester);
    await open(tester);
    await tester.tap(chip(pl.airPurifierModeMax));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    held.complete();
    await tester.pumpAndSettle();
    expect(byLogId('air_purifier.mode'), findsNothing);
    expect(find.byType(PrinterCard), findsOneWidget);
  });

  testWidgets('dismissed long before the answer, a refusal is still said', (
    tester,
  ) async {
    final held = commands.gate = Completer<void>();
    commands.error = const AuthException(AppErrorCode.forbidden);
    await pump(tester);
    await open(tester);
    await tester.tap(chip(pl.airPurifierModeMax));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(byLogId('air_purifier.mode'), findsNothing);
    held.complete();
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('a session that may not control reads but cannot switch', (
    tester,
  ) async {
    await pump(tester, refused: true);
    await open(tester);

    expect(find.text('25%'), findsOneWidget);
    await tester.tap(chip(pl.airPurifierModeOff), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(commands.calls, isEmpty);
  });

  testWidgets('the open sheet follows the purifier, and locks once it is '
      'unplugged', (tester) async {
    await pump(tester);
    await open(tester);

    statuses.report({
      2: _status(const AirPurifierState(mode: 'max', pm25: 60)),
    });
    await tester.pumpAndSettle();
    expect(find.text('60\u00a0µg/m³'), findsOneWidget);

    statuses.report({2: _status(null)});
    await tester.pumpAndSettle();
    await tester.tap(chip(pl.airPurifierModeOff), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(commands.calls, isEmpty);
  });

  testWidgets('the write the sheet sends, recorded for the live server', (
    tester,
  ) async {
    final dio = testDio();
    mockServer(dio).onPost(
      '/api/v1/printers/2/air-purifier',
      (server) => server.reply(200, {'success': true}),
      data: Matchers.any,
      queryParameters: {'mode': 'silent'},
    );
    final log = captureRequests(dio);
    await pump(tester, repo: PrinterCommandsRepository(dio));
    await open(tester);
    await tester.tap(chip(pl.airPurifierModeSilent));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(minutes: 1));

    // Replayed by `air_purifier_contract_test.dart`.
    expectSentAsRecorded('air_purifier', writesOf(log.requests));
  });
}
