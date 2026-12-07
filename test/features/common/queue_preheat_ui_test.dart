import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/core/models/queue_preheat.dart';
import 'package:bambuddy_mobile/core/settings/printer_card_layout.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:bambuddy_mobile/features/controller/controller_overview.dart';
import 'package:bambuddy_mobile/features/dashboard/widgets/printer_card.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/features/queue/queue_card_text.dart';
import 'package:bambuddy_mobile/features/wall/wall_tile.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:clock/clock.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';
import '../controller/controller_harness.dart';

QueuePreheat _preheat({
  bool soaking = false,
  bool timedOut = false,
  int? createdById = 4,
  Duration left = const Duration(seconds: 192),
}) => QueuePreheat(
  queueItemId: 7,
  createdById: createdById,
  jobName: 'Shelf bracket',
  soaking: soaking,
  bedTarget: 90,
  chamberTarget: 45,
  chamberMeasured: true,
  soakSeconds: 300,
  soakEndsAt: soaking ? clock.now().add(left) : null,
  timedOut: timedOut,
  chamberReached: timedOut ? 41 : null,
);

PrinterStatus _status(QueuePreheat? preheat) => PrinterStatus(
  id: 1,
  name: 'X1C',
  connected: true,
  state: 'FINISH',
  temperatures: const {'nozzle': 30, 'bed': 88, 'chamber': 31},
  queuePreheat: preheat,
);

class _Statuses extends PrinterStatusesNotifier {
  _Statuses(this.status);
  final PrinterStatus status;
  @override
  Map<int, PrinterStatus> build() => {status.id: status};
}

CurrentUser _user(List<String> permissions) => CurrentUser.fromJson({
  'id': 4,
  'username': 'tester',
  'role': 'user',
  'is_active': true,
  'is_admin': false,
  'permissions': permissions,
});

/// The queue's repository over a mock server that answers Start now with
/// [answer].
({Override override, RequestLog log}) _server([int answer = 200]) {
  final dio = testDio();
  final log = captureRequests(dio);
  mockServer(dio).onPost(
    '/api/v1/queue/7/start-now',
    (s) => s.reply(answer, {'detail': 'This job is not preheating'}),
  );
  return (
    override: queueRepositoryProvider.overrideWithValue(QueueRepository(dio)),
    log: log,
  );
}

Future<void> _pumpCard(
  WidgetTester tester,
  PrinterStatus status, {
  double scale = 1,
  bool collapsed = false,
  PrinterCardLayout layout = PrinterCardLayout.standard,
  CurrentUser? me,
  Override? server,
}) async {
  tester.view.physicalSize = const Size(360, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: neverRetry,
      overrides: layerOverrides(
        [
          fakeServerProfileOverride(),
          mediaAuthOverride(),
          inertFirmwareOverride,
          inertTotalPrintHoursOverride,
          inertChamberMaxOverride,
          ...inertCompactAmsOverrides,
          inertFilamentNamesOverride,
          ...inertHistorySupportOverrides,
          ...inertDashboardPollOverrides,
        ],
        [
          printerCardLayoutOverride(layout),
          printerStatusesProvider.overrideWith(() => _Statuses(status)),
          currentUserOverride(me),
          ?server,
        ],
      ),
      child: plApp(
        Scaffold(
          body: SingleChildScrollView(
            child: PrinterCard(
              item: PrinterWithStatus(
                printer: const Printer(id: 1, name: 'X1C'),
                status: status,
              ),
              collapsed: collapsed,
            ),
          ),
        ),
        builder: textScaled(scale),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapStart(WidgetTester tester, String id) async {
  await tester.ensureVisible(byLogId(id));
  await tester.pumpAndSettle();
  await tester.tap(byLogId(id));
  await tester.pumpAndSettle();
}

OutlinedButton _button(WidgetTester tester, String id) =>
    tester.widget<OutlinedButton>(
      find.descendant(
        of: byLogId(id),
        matching: find.byType(OutlinedButton),
        matchRoot: true,
      ),
    );

final _temps = '${pl.preheatBed('88', 90)} · ${pl.preheatChamber('31', 45)}';

void main() {
  group('the printer card', () {
    for (final layout in PrinterCardLayout.values) {
      for (final scale in [1.0, 1.5, 2.0]) {
        testWidgets(
          '${layout.name}: the stage in place of Finished (×$scale)',
          (tester) async {
            await _pumpCard(
              tester,
              _status(_preheat()),
              layout: layout,
              scale: scale,
            );

            expect(find.text('FINISH'), findsNothing);
            expect(find.text('Shelf bracket'), findsOneWidget);
            expect(find.text(_temps), findsOneWidget);
            expect(
              tester.getSize(byLogId('printer.start_now')).height,
              greaterThanOrEqualTo(48),
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets('the soak counts down', (tester) async {
      await _pumpCard(tester, _status(_preheat(soaking: true)));
      expect(find.text(pl.preheatSoakLeft('3:12')), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));

      expect(find.text(pl.preheatSoakLeft('3:10')), findsOneWidget);
    });

    testWidgets('a wait that ran out says what it gave up on', (tester) async {
      await _pumpCard(tester, _status(_preheat(soaking: true, timedOut: true)));

      expect(find.text(pl.preheatShortChamber(41, 45)), findsOneWidget);
    });

    testWidgets('collapsed: the stage and its bar, no button', (tester) async {
      await _pumpCard(tester, _status(_preheat()), collapsed: true);

      expect(find.text(pl.preheatHeating.toUpperCase()), findsOneWidget);
      expect(byLogId('printer.start_now'), findsNothing);
    });

    testWidgets('without a stage the card is as before', (tester) async {
      await _pumpCard(tester, _status(null));

      expect(find.text('FINISH'), findsOneWidget);
      expect(byLogId('printer.start_now'), findsNothing);
    });

    testWidgets('Start now sends the job once', (tester) async {
      final server = _server();
      await _pumpCard(tester, _status(_preheat()), server: server.override);

      await _tapStart(tester, 'printer.start_now');
      await _tapStart(tester, 'printer.start_now');

      expectSentAsRecorded(
        'queue_preheat_start_now',
        writesOf(server.log.requests),
      );
      expect(_button(tester, 'printer.start_now').onPressed, isNull);
    });

    testWidgets('two taps in one frame send once', (tester) async {
      final server = _server();
      await _pumpCard(tester, _status(_preheat()), server: server.override);

      await tester.tap(byLogId('printer.start_now'));
      await tester.tap(byLogId('printer.start_now'));
      await tester.pumpAndSettle();

      expect(writesOf(server.log.requests), hasLength(1));
    });

    testWidgets('a stage that just ended says so and frees the button', (
      tester,
    ) async {
      final server = _server(409);
      await _pumpCard(tester, _status(_preheat()), server: server.override);

      await _tapStart(tester, 'printer.start_now');

      expect(find.text(pl.preheatGone), findsOneWidget);
      expect(_button(tester, 'printer.start_now').onPressed, isNotNull);
    });

    testWidgets('only who may update that job gets the button', (tester) async {
      final own = _user(['queue:update_own']);
      await _pumpCard(tester, _status(_preheat(createdById: 5)), me: own);
      expect(byLogId('printer.start_now'), findsNothing);

      await _pumpCard(tester, _status(_preheat()), me: own);
      expect(byLogId('printer.start_now'), findsOneWidget);
    });
  });

  group('the queue card', () {
    Future<void> pumpText(
      WidgetTester tester,
      QueueItem item, {
      QueuePreheat? preheat,
      double scale = 1,
      Override? server,
    }) async {
      await pumpPhone(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(width: 220, child: QueueCardText(item: item)),
          ),
        ),
        overrides: [
          noServerProfileOverride,
          printerStatusesProvider.overrideWith(
            () => _Statuses(_status(preheat)),
          ),
          currentUserOverride(null),
          ?server,
        ],
        builder: textScaled(scale),
      );
      await tester.pumpAndSettle();
    }

    QueueItem job({int id = 7, String status = 'pending', Object? note}) =>
        QueueItem.fromJson({
          'id': id,
          'position': 1,
          'status': status,
          'printer_id': 1,
          'archive_name': 'Shelf bracket',
          'preheat_note': note,
        });

    for (final scale in [1.0, 2.0]) {
      testWidgets('the job that is heating says so (×$scale)', (tester) async {
        final server = _server();
        await pumpText(
          tester,
          job(),
          preheat: _preheat(soaking: true),
          scale: scale,
          server: server.override,
        );

        expect(
          find.text('${pl.preheatSoaking} · ${pl.preheatSoakLeft('3:12')}'),
          findsOneWidget,
        );
        expect(find.text(_temps), findsOneWidget);
        await _tapStart(tester, 'queue.start_now');
        expect(writesOf(server.log.requests), hasLength(1));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('another job on that printer says nothing', (tester) async {
      await pumpText(tester, job(id: 8), preheat: _preheat());

      expect(byLogId('queue.start_now'), findsNothing);
      expect(find.text(_temps), findsNothing);
    });

    testWidgets('a job sent short of its targets keeps the note', (
      tester,
    ) async {
      await pumpText(
        tester,
        job(
          status: 'printing',
          note: {
            'kind': 'max_wait',
            'waited_seconds': 900,
            'bed': 90,
            'bed_target': 90,
            'chamber': 38,
            'chamber_target': 45,
          },
        ),
      );

      expect(find.text(pl.preheatNoteChamber(15, 38, 45)), findsOneWidget);
    });
  });

  group('the wall', () {
    for (final scale in [1.0, 2.0]) {
      testWidgets('a tile says the stage, with no button (×$scale)', (
        tester,
      ) async {
        await pumpPhone(
          tester,
          Center(
            child: SizedBox(
              width: 260,
              height: 190,
              child: WallTile(
                item: PrinterWithStatus(
                  printer: const Printer(id: 1, name: 'X1C'),
                  status: _status(_preheat(soaking: true)),
                ),
                camera: false,
              ),
            ),
          ),
          overrides: [fakeServerProfileOverride()],
          builder: textScaled(scale),
        );
        await tester.pump();

        expect(find.text(pl.preheatSoaking.toUpperCase()), findsOneWidget);
        expect(find.text(pl.preheatSoakLeft('3:12')), findsOneWidget);
        expect(find.byType(OutlinedButton), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('the controller at large text keeps its lines whole', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpControllerPanel(
      tester,
      const Scaffold(body: ControllerOverview(printerId: 1)),
      status: _status(_preheat(soaking: true)),
      size: const Size(740, 360),
      overrides: [currentUserOverride(null), ...inertDashboardPollOverrides],
    );
    // Lets the mock server answer what the panel asks on its way up.
    await tester.pump(const Duration(milliseconds: 100));

    for (final line in [
      '${pl.preheatSoaking} · ${pl.preheatSoakLeft('3:12')}',
      _temps,
    ]) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(line));
      expect(paragraph.didExceedMaxLines, isFalse, reason: line);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('the controller: the stage, and Start now with the buttons', (
    tester,
  ) async {
    final server = _server();
    await pumpControllerPanel(
      tester,
      const Scaffold(body: ControllerOverview(printerId: 1)),
      status: _status(_preheat()),
      overrides: [
        server.override,
        currentUserOverride(null),
        ...inertDashboardPollOverrides,
      ],
    );
    await tester.pump();

    expect(find.text(pl.preheatHeating), findsOneWidget);
    expect(find.text('Shelf bracket'), findsOneWidget);
    await _tapStart(tester, 'controller.start_now');
    expect(writesOf(server.log.requests), hasLength(1));
    expect(tester.takeException(), isNull);
  });
}
