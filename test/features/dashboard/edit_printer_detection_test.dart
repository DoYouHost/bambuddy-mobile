import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/liveview_camera.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/add_printer_screen.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';

Printer _printer({bool serves = true, String? camera, bool atStart = false}) =>
    Printer.fromJson({
      'id': 1,
      'name': 'H2D',
      'model': 'H2D',
      'ip_address': '192.168.4.21',
      'serial_number': '0948000000000000',
      if (serves) ...{
        'detection_camera': camera,
        'detection_camera_at_print_start': atStart,
      },
    });

const _two = PrinterStatus(
  id: 1,
  connected: true,
  cameras: LiveviewCamera.values,
  activeCamera: LiveviewCamera.chamber,
);

/// The camera failure detection reads, in the printer edit form (#3870).
void main() {
  late RequestLog log;

  /// Refuses the save of the detection camera while set.
  late bool refuses;
  setUp(() => refuses = false);

  Future<void> pump(
    WidgetTester tester,
    Printer printer, {
    PrinterStatus? status = _two,
    double scale = 1,
  }) async {
    usePhoneWindow(tester, dp: 3000);
    final dio = testDio()
      ..httpClientAdapter = ScriptedAdapter((RequestOptions o) {
        if (o.path == Endpoints.printersDiagnostic) {
          return jsonReply({'overall': 'ok', 'checks': const <Object>[]});
        }
        if (refuses && (o.data as Map).containsKey('detection_camera')) {
          return jsonReply({'detail': 'boom'}, 500);
        }
        return jsonReply({'id': 1, 'name': 'H2D'});
      });
    log = captureRequests(dio);
    await pumpPhone(
      tester,
      AddPrinterScreen(printer: printer),
      builder: textScaled(scale),
      overrides: [
        noServerProfileOverride,
        printersRepositoryProvider.overrideWithValue(PrintersRepository(dio)),
        fixedDashboardOverride(),
        serverSettingsOverride(const {'currency': 'PLN'}),
        printerStatusesProvider.overrideWith(() => FixedStatuses({1: ?status})),
      ],
    );
    await tester.pumpAndSettle();
  }

  final combo = byLogId('add_printer.detection_camera');
  final atStart = byLogId('add_printer.detection_at_start');

  Future<void> choose(WidgetTester tester, LiveviewCamera camera) async {
    await tester.ensureVisible(combo);
    await tester.tap(combo);
    await tester.pumpAndSettle();
    await tester.tap(
      byLogId('add_printer.detection_camera.${camera.wire}').last,
    );
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.ensureVisible(find.text(pl.editPrinterSubmit));
    await tester.tap(find.text(pl.editPrinterSubmit));
    await tester.pumpAndSettle();
  }

  List<SentWrite> patches() =>
      writesOf(log.requests.where((r) => r.method == 'PATCH'));

  testWidgets('offered for two cameras only', (tester) async {
    await pump(tester, _printer());
    expect(combo, findsOneWidget);
    expect(atStart, findsOneWidget);

    await pump(tester, _printer(serves: false));
    expect(combo, findsNothing);
    expect(atStart, findsNothing);
  });

  testWidgets('one camera: not offered', (tester) async {
    await pump(
      tester,
      _printer(),
      status: const PrinterStatus(
        id: 1,
        connected: true,
        cameras: [LiveviewCamera.chamber],
      ),
    );
    expect(combo, findsNothing);
  });

  testWidgets('offline, a choice made before stays editable', (tester) async {
    await pump(tester, _printer(camera: 'birdseye'), status: null);
    expect(combo, findsOneWidget);
    expect(find.text('BirdsEye'), findsWidgets);
  });

  testWidgets('a save that leaves both alone sends neither', (tester) async {
    await pump(tester, _printer(camera: 'birdseye', atStart: true));
    await save(tester);

    expect(patches(), hasLength(1));
    expect(patches().single.body, isNot(contains('detection_camera')));
    expect(
      patches().single.body,
      isNot(contains('detection_camera_at_print_start')),
    );
  });

  testWidgets('both changed go out together, after the form', (tester) async {
    await pump(tester, _printer());
    await choose(tester, LiveviewCamera.birdseye);
    await tester.ensureVisible(atStart);
    await tester.tap(atStart);
    await tester.pump();
    await save(tester);

    expect(patches(), hasLength(2));
    // Replayed by `liveview_camera_contract_test.dart`.
    expectSentAsRecorded('detection_camera', [patches().last]);
  });

  testWidgets('only the switch turned off sends only the switch', (
    tester,
  ) async {
    await pump(tester, _printer(camera: 'birdseye', atStart: true));
    await tester.ensureVisible(atStart);
    await tester.tap(atStart);
    await tester.pump();
    await save(tester);

    expect(patches().last.body, {'detection_camera_at_print_start': false});
  });

  testWidgets('picked and put back is no change', (tester) async {
    await pump(tester, _printer());
    await choose(tester, LiveviewCamera.birdseye);
    await choose(tester, LiveviewCamera.chamber);
    await save(tester);
    expect(patches(), hasLength(1));
  });

  testWidgets('a refused choice keeps the form open to try again', (
    tester,
  ) async {
    refuses = true;
    await pump(tester, _printer());
    await choose(tester, LiveviewCamera.birdseye);
    await save(tester);
    expect(combo, findsOneWidget);

    refuses = false;
    await save(tester);
    expect(patches().last.body, {'detection_camera': 'birdseye'});
    expect(combo, findsNothing);
  });

  for (final scale in testTextScales) {
    testWidgets('fits at $scale', (tester) async {
      await pump(tester, _printer(), scale: scale);
      expect(tester.takeException(), isNull);
      expect(atStart, findsOneWidget);
    });
  }
}
