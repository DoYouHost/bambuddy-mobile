import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/settings/label_print_prefs.dart';
import 'package:bambuddy_mobile/data/inventory_repository.dart';
import 'package:bambuddy_mobile/data/inventory_source.dart';
import 'package:bambuddy_mobile/data/server_label_printer_repository.dart';
import 'package:bambuddy_mobile/data/server_settings_repository.dart';
import 'package:bambuddy_mobile/features/common/label_job_snacks.dart';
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

/// "Print label after saving" on a new spool (#3612).
class _Prefs extends LabelPrintPrefsNotifier {
  _Prefs(this.initial);

  final LabelPrintPrefs initial;

  @override
  LabelPrintPrefs build() => initial;

  @override
  Future<void> set(LabelPrintPrefs prefs) async => state = prefs;
}

class _Switched extends Notifier<bool> {
  @override
  bool build() => false;

  void flip() => state = true;
}

/// The app pointed at another server.
final _switched = NotifierProvider<_Switched, bool>(_Switched.new);

const _holds62 = {'label_printer_configured': true, 'label_printer_tape': '62'};

void main() {
  late DioAdapter server;
  late RequestLog log;

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    Map<String, dynamic> flags = _holds62,
    LabelPrintPrefs prefs = const LabelPrintPrefs(),
    Map<String, Object?> job = const {
      'state': 'done',
      'printed': 1,
      'total': 1,
    },
    Duration? createDelay,
    Duration? flagsDelay,
    InventoryRepository? Function()? otherServer,
  }) async {
    tester.view.physicalSize = const Size(411, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dio = testDio();
    server = mockServer(dio);
    log = captureRequests(dio);
    server.onPost(
      Endpoints.inventorySpools,
      (r) => r.reply(200, {'id': 41, 'material': 'PLA'}, delay: createDelay),
      data: Matchers.any,
    );
    server.onGet(
      Endpoints.inventorySpools,
      (r) => r.reply(200, <Object>[]),
      queryParameters: {'include_archived': false},
    );
    server.onPost(
      Endpoints.inventoryLabelsPrint,
      (r) => r.reply(202, {'job_id': 'j1', 'total': 1}),
      data: Matchers.any,
    );
    server.onGet(Endpoints.labelPrintJob('j1'), (r) => r.reply(200, job));
    if (flagsDelay != null) {
      server.onGet(
        Endpoints.uiFlags,
        (r) => r.reply(200, flags, delay: flagsDelay),
      );
    }
    await pumpPhone(
      tester,
      const InventoryScreen(),
      overrides: [
        fakeServerProfileOverride(),
        inventoryProvider.overrideWith(() => FixedInventory(InventoryState())),
        inventoryRepositoryProvider.overrideWith(
          (ref) =>
              (ref.watch(_switched) ? otherServer?.call() : null) ??
              InventoryRepository(NativeInventorySource(dio)),
        ),
        serverLabelPrinterRepositoryProvider.overrideWithValue(
          ServerLabelPrinterRepository(dio),
        ),
        // Slow flags come the real way, over the repository.
        if (flagsDelay == null)
          serverLabelFlagsProvider.overrideWith((ref) async => flags)
        else
          serverSettingsRepositoryProvider.overrideWithValue(
            ServerSettingsRepository(dio),
          ),
        labelPrintPrefsProvider.overrideWith(() => _Prefs(prefs)),
      ],
    );
    await settle(tester);
    await tester.tap(byLogId('inventory.add_spool'));
    await settle(tester);
    return ProviderScope.containerOf(
      tester.element(find.byType(InventoryScreen)),
    );
  }

  Future<void> save(WidgetTester tester) async {
    await tester.enterText(
      find.descendant(
        of: byLogId('spool_form.material'),
        matching: find.byType(TextField),
      ),
      'PLA',
    );
    await tester.tap(byLogId('spool_form.save'));
    await settle(tester);
  }

  /// "Spool added" shows first; what the printer said follows it.
  Future<void> afterTheSavedMessage(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  final box = byLogId('spool_form.print_label');

  testWidgets('ticked, the new spool\'s label goes to the printer', (
    tester,
  ) async {
    final container = await pump(tester);
    await tester.tap(box);
    await settle(tester);
    expect(container.read(labelPrintPrefsProvider).printAfterSave, isTrue);

    await save(tester);
    expect(find.text(pl.inventorySpoolCreated), findsOneWidget);
    await afterTheSavedMessage(tester);

    expect(find.text(pl.labelJobPrinted(1)), findsOneWidget);
    expectSentAsRecorded(
      'spool_print_after_save',
      writesOf(log.requests).where((w) => w.path.endsWith('/print')).toList(),
    );
  });

  testWidgets('not ticked, nothing is printed', (tester) async {
    await pump(tester);
    await save(tester);

    expect(
      writesOf(log.requests).map((w) => w.path),
      isNot(contains(Endpoints.inventoryLabelsPrint)),
    );
  });

  testWidgets('a label that does not print says the spool is saved', (
    tester,
  ) async {
    await pump(
      tester,
      prefs: const LabelPrintPrefs(printAfterSave: true),
      job: const {'state': 'failed', 'printed': 0, 'error': 'Cover open'},
    );
    await save(tester);
    await afterTheSavedMessage(tester);

    expect(find.text(pl.spoolLabelPrintFailed('Cover open')), findsOneWidget);
  });

  testWidgets('many spools go in pieces, and a failure says how far it got', (
    tester,
  ) async {
    final dio = testDio();
    mockServer(dio)
      ..onGet(
        Endpoints.labelPrintJob('first'),
        (r) => r.reply(200, {'state': 'done', 'printed': 100}),
      )
      ..onGet(
        Endpoints.labelPrintJob('second'),
        (r) => r.reply(200, {'state': 'failed', 'error': 'Out of tape'}),
      );
    await pumpPhone(tester, const Scaffold(), overrides: []);
    final asked = <int>[];
    await tester.runAsync(
      () => printLabelsAfterSave(
        spoolIds: [for (var i = 0; i < 250; i++) i],
        lengthMm: 40,
        queue: (ids) async {
          asked.add(ids.length);
          return (
            id: asked.length == 1 ? 'first' : 'second',
            total: ids.length,
          );
        },
        printer: ServerLabelPrinterRepository(dio),
        messenger: tester.state<ScaffoldMessengerState>(
          find.byType(ScaffoldMessenger),
        ),
        l10n: pl,
      ),
    );
    await tester.pumpAndSettle();

    // The third piece is not sent after the second failed.
    expect(asked, [100, 100]);
    expect(
      find.text(pl.spoolLabelPrintPartial(100, 250, 'Out of tape')),
      findsOneWidget,
    );
  });

  testWidgets('closing the form while it saves still prints the label', (
    tester,
  ) async {
    await pump(
      tester,
      prefs: const LabelPrintPrefs(printAfterSave: true),
      createDelay: const Duration(seconds: 2),
    );
    await tester.enterText(
      find.descendant(
        of: byLogId('spool_form.material'),
        matching: find.byType(TextField),
      ),
      'PLA',
    );
    await tester.tap(byLogId('spool_form.save'));
    await tester.pump();
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    // The sheet is gone before the server answers.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(
      writesOf(log.requests).map((w) => w.path),
      contains(Endpoints.inventoryLabelsPrint),
    );
  });

  testWidgets('a save quicker than the flags still prints', (tester) async {
    await pump(
      tester,
      prefs: const LabelPrintPrefs(printAfterSave: true),
      flagsDelay: const Duration(seconds: 3),
    );
    expect(box, findsNothing, reason: 'the flags are still out');
    await save(tester);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(
      writesOf(log.requests).map((w) => w.path),
      contains(Endpoints.inventoryLabelsPrint),
    );
  });

  testWidgets('a server changed while the save is out is not asked to print '
      'the old one\'s spool', (tester) async {
    final other = testDio();
    mockServer(other);
    final asked = captureRequests(other);
    final container = await pump(
      tester,
      prefs: const LabelPrintPrefs(printAfterSave: true),
      createDelay: const Duration(seconds: 2),
      otherServer: () => InventoryRepository(NativeInventorySource(other)),
    );
    await save(tester);
    container.read(_switched.notifier).flip();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(writesOf(asked.requests), isEmpty);
    expect(
      writesOf(log.requests).map((w) => w.path),
      contains(Endpoints.inventoryLabelsPrint),
    );
  });

  testWidgets('not offered without a printer, or by an older server', (
    tester,
  ) async {
    await pump(
      tester,
      flags: {'label_printer_configured': false},
      prefs: const LabelPrintPrefs(printAfterSave: true),
    );
    expect(box, findsNothing);
    await save(tester);
    expect(
      writesOf(log.requests).map((w) => w.path),
      isNot(contains(Endpoints.inventoryLabelsPrint)),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await pump(tester, flags: const {});
    expect(box, findsNothing);
  });
}
