import 'dart:async';

import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/core/models/spool_label.dart';
import 'package:bambuddy_mobile/core/settings/label_print_prefs.dart';
import 'package:bambuddy_mobile/data/inventory_repository.dart';
import 'package:bambuddy_mobile/data/inventory_source.dart';
import 'package:bambuddy_mobile/data/server_label_printer_repository.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_providers.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_screen.dart';
import 'package:bambuddy_mobile/features/label_printer/label_printer_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:material_ui/material_ui.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';
import '../../helpers/memory_label_prefs.dart';

/// Spool labels on the server's own printer (#3612), tap by tap.
class _NoUrl extends LabelPrinterUrlNotifier {
  @override
  String? build() => null;

  @override
  Future<void> refresh({discover, verify}) async {}
}

List<Spool> _spools(int count) => [
  for (var i = 1; i <= count; i++)
    Spool(id: i, material: 'PLA', brand: 'Bambu'),
];

const _holds62 = {'label_printer_configured': true, 'label_printer_tape': '62'};

void main() {
  late DioAdapter server;
  late RequestLog log;

  Future<void> pump(
    WidgetTester tester, {
    Map<String, dynamic> flags = _holds62,
    int spools = 2,
    void Function(DioAdapter server)? routes,
    double scale = 1,
    LabelPrintPrefs prefs = const LabelPrintPrefs(),
    bool fieldsGate = true,
    bool newStock = true,
    bool fieldsPending = false,
    Future<Map<String, dynamic>>? flagsAnswer,
  }) async {
    tester.view.physicalSize = const Size(411, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dio = testDio();
    server = mockServer(dio);
    log = captureRequests(dio);
    routes?.call(server);
    await pumpPhone(
      tester,
      const InventoryScreen(),
      builder: textScaled(scale),
      overrides: [
        fakeServerProfileOverride(),
        inertGroupSpoolsOverride,
        inventoryProvider.overrideWith(
          () => FixedInventory(InventoryState(spools: _spools(spools))),
        ),
        inventoryRepositoryProvider.overrideWithValue(
          InventoryRepository(NativeInventorySource(dio)),
        ),
        serverLabelPrinterRepositoryProvider.overrideWithValue(
          ServerLabelPrinterRepository(dio),
        ),
        serverLabelFlagsProvider.overrideWith(
          (ref) => flagsAnswer ?? Future.value(flags),
        ),
        labelPrinterUrlProvider.overrideWith(_NoUrl.new),
        memoryLabelPrefs(prefs),
        labelStock141Provider.overrideWithValue(AsyncData(newStock)),
        labelFieldsProvider.overrideWithValue(
          fieldsPending ? const AsyncLoading() : AsyncData(fieldsGate),
        ),
        labelStartingPositionProvider.overrideWithValue(const AsyncData(false)),
        labelTemplatesSupportedProvider.overrideWithValue(
          const AsyncData(false),
        ),
        labelTemplatesProvider.overrideWith((ref) async => const []),
      ],
    );
    await settle(tester);
  }

  Future<void> openTemplates(WidgetTester tester, {int spools = 2}) async {
    await tester.tap(find.byTooltip(pl.inventoryLabelsPrintAll));
    await settle(tester);
    await tester.tap(find.text('${pl.inventoryLabelsPrint} ($spools)'));
    await settle(tester);
  }

  Future<void> openRoll(WidgetTester tester, {int spools = 2}) async {
    await openTemplates(tester, spools: spools);
    await tester.ensureVisible(byLogId('labels.roll'));
    await tester.tap(byLogId('labels.roll'));
    await settle(tester);
  }

  bool canPrint(WidgetTester tester) =>
      tester
          .widget<ButtonStyleButton>(
            find.descendant(
              of: byLogId('label_options.print'),
              matching: find.bySubtype<ButtonStyleButton>(),
            ),
          )
          .onPressed !=
      null;

  Future<void> print(WidgetTester tester) async {
    await tester.tap(byLogId('label_options.print'));
    await tester.pump();
  }

  Future<void> pickTape(WidgetTester tester, String label) async {
    await tester.tap(byLogId('label_options.tape'));
    await settle(tester);
    await tester.tap(find.text(label).last);
    await settle(tester);
  }

  Finder lengthField() => find.descendant(
    of: byLogId('label_options.length'),
    matching: find.byType(TextField),
  );

  void jobAnswers(DioAdapter s, Map<String, Object?> job) {
    s.onPost(
      Endpoints.inventoryLabelsPrint,
      (r) => r.reply(202, {'job_id': 'j1', 'total': 2}),
      data: Matchers.any,
    );
    s.onGet(Endpoints.labelPrintJob('j1'), (r) => r.reply(200, job));
  }

  testWidgets('Print does nothing while the options are still on their way', (
    tester,
  ) async {
    await pump(tester, fieldsPending: true);
    await openRoll(tester);

    await tester.tap(find.text('${pl.inventoryLabelsPrint} (2)'));
    await settle(tester);

    expect(byLogId('labels.roll'), findsNothing);
  });

  testWidgets('the label list waits for the flags and opens once', (
    tester,
  ) async {
    final flags = Completer<Map<String, dynamic>>();
    await pump(tester, flagsAnswer: flags.future);
    await openTemplates(tester);
    expect(byLogId('labels.roll'), findsNothing);
    await tester.tap(
      find.textContaining(pl.inventoryLabelsPrint).last,
      warnIfMissed: false,
    );

    flags.complete(_holds62);
    await settle(tester);

    expect(byLogId('labels.roll'), findsOneWidget);
  });

  testWidgets('prints on the server and says when it is done', (tester) async {
    await pump(
      tester,
      routes: (s) => jobAnswers(s, {'state': 'done', 'printed': 2, 'total': 2}),
    );
    await openRoll(tester);

    // The server's printer is what a roll goes to unless told otherwise.
    expect(find.text(pl.labelSendServerPrinter), findsWidgets);
    expect(find.text(pl.labelServerPrintNote), findsOneWidget);
    expect(find.text(pl.labelFormatTitle), findsNothing);

    await tester.enterText(lengthField(), '45');
    await settle(tester);
    await print(tester);
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);

    expect(find.text(pl.labelJobPrinted(2)), findsOneWidget);
    expect(byLogId('label_options.print'), findsNothing);
    expectSentAsRecorded('server_label_print', writesOf(log.requests));
  });

  testWidgets('a print that fails says why', (tester) async {
    await pump(
      tester,
      routes: (s) => jobAnswers(s, {
        'state': 'failed',
        'printed': 0,
        'total': 2,
        'error': 'Label printer not reachable',
      }),
    );
    await openRoll(tester);
    await print(tester);
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);

    expect(
      find.text(pl.labelJobError('Label printer not reachable')),
      findsOneWidget,
    );
  });

  testWidgets('a refused print leaves the spools picked to try again', (
    tester,
  ) async {
    await pump(
      tester,
      routes: (s) => s.onPost(
        Endpoints.inventoryLabelsPrint,
        (r) => r.reply(503, {'detail': 'Too many labels are waiting'}),
        data: Matchers.any,
      ),
    );
    await openRoll(tester);
    await print(tester);
    await settle(tester);

    expect(
      find.text(pl.labelJobError('Too many labels are waiting')),
      findsOneWidget,
    );
    expect(byLogId('labels.print'), findsOneWidget);
  });

  testWidgets('lines the sheet does not show are not sent', (tester) async {
    await pump(
      tester,
      fieldsGate: false,
      routes: (s) => jobAnswers(s, {'state': 'done', 'printed': 2, 'total': 2}),
    );
    await openRoll(tester);
    await print(tester);
    await settle(tester);

    expect(
      (writesOf(log.requests).single.body! as Map).keys,
      isNot(contains('fields')),
    );
  });

  testWidgets('an answer that is no job is said in the app\'s words', (
    tester,
  ) async {
    await pump(
      tester,
      routes: (s) => s.onPost(
        Endpoints.inventoryLabelsPrint,
        (r) => r.reply(200, {'page': 'sign in'}),
        data: Matchers.any,
      ),
    );
    await openRoll(tester);
    await print(tester);
    await settle(tester);

    expect(find.textContaining('job_id'), findsNothing);
    expect(find.text(pl.errMalformedResponse), findsOneWidget);
  });

  testWidgets('another tape than the printer holds cannot be printed', (
    tester,
  ) async {
    await pump(tester);
    await openRoll(tester);
    await pickTape(tester, '50 mm (DK-22223)');

    expect(
      find.text(pl.labelServerPrintWrongTape('62 mm (DK-22205)')),
      findsOneWidget,
    );
    expect(canPrint(tester), isFalse);

    await pickTape(tester, '62 mm (DK-22205)');
    expect(canPrint(tester), isTrue);
  });

  testWidgets('a length the server would refuse blocks the print', (
    tester,
  ) async {
    await pump(tester);
    await openRoll(tester);

    for (final bad in ['', '19', '201', 'x']) {
      await tester.enterText(lengthField(), bad);
      await settle(tester);
      expect(
        find.text(pl.labelRollLengthInvalid(20, 200)),
        findsOneWidget,
        reason: bad,
      );
      expect(canPrint(tester), isFalse, reason: bad);
    }
    await tester.enterText(lengthField(), '62,5');
    await settle(tester);
    expect(canPrint(tester), isTrue);
  });

  testWidgets('die-cut labels have their own length', (tester) async {
    await pump(
      tester,
      flags: {'label_printer_configured': true, 'label_printer_tape': '29x90'},
    );
    await openRoll(tester);

    expect(byLogId('label_options.length'), findsNothing);
    expect(find.text('90'), findsOneWidget);
    expect(canPrint(tester), isTrue);
  });

  testWidgets('more labels than one print takes are refused up front', (
    tester,
  ) async {
    await pump(tester, spools: 101);
    await openRoll(tester, spools: 101);

    expect(find.text(pl.labelServerPrintTooMany(100)), findsOneWidget);
    expect(canPrint(tester), isFalse);
  });

  testWidgets('a long run of long labels is over the tape limit', (
    tester,
  ) async {
    await pump(tester, spools: 21);
    await openRoll(tester, spools: 21);
    await tester.enterText(lengthField(), '200');
    await settle(tester);

    expect(find.text(pl.labelServerPrintTooLong(4200, 4000)), findsOneWidget);
    expect(canPrint(tester), isFalse);
  });

  testWidgets('a printer holding 62 x 29 die-cut labels starts on them', (
    tester,
  ) async {
    await pump(
      tester,
      flags: {'label_printer_configured': true, 'label_printer_tape': '62x29'},
    );
    await openRoll(tester);

    // The tape the server holds, so nothing is refused and Print is live.
    expect(find.textContaining('(DK-11209)'), findsWidgets);
    expect(canPrint(tester), isTrue);
  });

  testWidgets('a die-cut tape chosen on a newer server is not carried over', (
    tester,
  ) async {
    await pump(
      tester,
      newStock: false,
      prefs: const LabelPrintPrefs(rollTape: '62x29'),
    );
    await openRoll(tester);

    expect(find.textContaining('(DK-11209)'), findsNothing);
    expect(canPrint(tester), isTrue);
  });

  testWidgets('without a printer the roll still renders to a file', (
    tester,
  ) async {
    await pump(
      tester,
      flags: {'label_printer_configured': false, 'label_printer_tape': ''},
    );
    await openRoll(tester);

    expect(find.text(pl.labelSendServerPrinter), findsNothing);
    await tester.ensureVisible(byLogId('label_options.more'));
    await tester.tap(byLogId('label_options.more'));
    await settle(tester);
    expect(find.text(pl.labelFormatTitle), findsOneWidget);
    expect(find.text(pl.labelServerPrintNote), findsNothing);
  });

  testWidgets('another format says the printer takes the roll only', (
    tester,
  ) async {
    await pump(tester);
    await openTemplates(tester);
    await tester.tap(find.text(pl.inventoryLabelsBox62));
    await settle(tester);

    expect(find.text(pl.labelServerPrintRollOnly), findsOneWidget);
    expect(find.text(pl.labelSendServerPrinter), findsNothing);
  });

  testWidgets('an older server offers no roll', (tester) async {
    await pump(tester, flags: const {});
    await openTemplates(tester);

    expect(byLogId('labels.roll'), findsNothing);
    expect(find.text(pl.inventoryLabelsBox62), findsOneWidget);
  });

  testWidgets('a PNG choice made earlier does not hide the other targets', (
    tester,
  ) async {
    await pump(
      tester,
      prefs: const LabelPrintPrefs(format: SpoolLabelFormat.png),
    );
    await openRoll(tester);
    await tester.tap(byLogId('label_options.destination'));
    await settle(tester);
    expect(find.text(pl.labelSendSystem), findsWidgets);

    await tester.tap(find.text(pl.labelSendSystem).last);
    await settle(tester);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(InventoryScreen)),
    );
    expect(
      container.read(labelPrintPrefsProvider).format,
      SpoolLabelFormat.pdf,
    );
  });

  testWidgets('die-cut labels over the limit are not told to be shorter', (
    tester,
  ) async {
    await pump(
      tester,
      spools: 45,
      flags: {'label_printer_configured': true, 'label_printer_tape': '29x90'},
    );
    await openRoll(tester, spools: 45);

    expect(
      find.text(pl.labelServerPrintTooLongFixed(4050, 4000)),
      findsOneWidget,
    );
  });

  for (final scale in testTextScales) {
    testWidgets('the roll options lay out at $scale', (tester) async {
      await pump(tester, scale: scale);
      await openRoll(tester);

      expect(byLogId('label_options.print'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
