import 'dart:async';

import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/features/files/queue_target_sheet.dart';
import 'package:bambuddy_mobile/features/queue/queue_edit_screen.dart';
import 'package:bambuddy_mobile/features/queue/queue_providers.dart';
import 'package:bambuddy_mobile/features/queue/queue_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';
import 'queue_fakes.dart';
import 'queue_form_harness.dart';

/// A printer that cannot run the file's G-code is listed but cannot be picked
/// (#3843), in every place of the phone app that names a printer. The watch's
/// is in `wear_queue_test.dart`.
void main() {
  setUp(setUpQueueForm);

  const p1s = Printer(id: 1, name: 'Workshop', model: 'P1S');
  const mini = Printer(id: 2, name: 'Desk', model: 'A1 mini');

  Finder option(String name) => find.descendant(
    of: byLogId('queue_edit.printer'),
    matching: find.text(name),
  );

  bool saveEnabled(WidgetTester tester) =>
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, pl.queueEditSave),
          )
          .onPressed !=
      null;

  QueueItem job({int? printerId = 1, String? slicedFor = 'X1C'}) =>
      QueueItem.fromJson({
        'id': 5,
        'position': 1,
        'status': 'pending',
        'archive_id': 77,
        'printer_id': printerId,
        'sliced_for_model': slicedFor,
      });

  Widget form(QueueItem item) => queueFormScreen(
    item,
    mode: QueueEditMode.edit,
    schedule: QueueScheduleType.queue,
    printers: const [p1s, mini],
  );

  group('the queue form', () {
    testWidgets('lists the other model off, with the reason', (tester) async {
      await tester.pumpWidget(form(job()));
      await tester.pumpAndSettle();
      await openQueueFormPrinterSelect(tester);

      expect(find.text(pl.queuePrinterWrongGcode('X1C')), findsOneWidget);
      await tester.tap(option('Desk'), warnIfMissed: false);
      await tester.pumpAndSettle();
      await submitQueueForm(tester, edit: true);

      expect(capturedBody?['printer_id'], 1);
    });

    testWidgets('a job already on the wrong printer cannot be saved until it '
        'moves', (tester) async {
      await tester.pumpWidget(form(job(printerId: 2)));
      await tester.pumpAndSettle();

      expect(
        find.text(pl.queuePrinterWrongGcodeNote('X1C', 'A1 mini')),
        findsOneWidget,
      );
      expect(saveEnabled(tester), isFalse);

      await openQueueFormPrinterSelect(tester);
      await tester.tap(option('Workshop'));
      await tester.pumpAndSettle();

      expect(saveEnabled(tester), isTrue);
      expect(
        find.text(pl.queuePrinterWrongGcodeNote('X1C', 'A1 mini')),
        findsNothing,
      );
    });

    testWidgets('a file that names no model goes anywhere', (tester) async {
      await tester.pumpWidget(form(job(printerId: 2, slicedFor: null)));
      await tester.pumpAndSettle();

      expect(saveEnabled(tester), isTrue);
      await openQueueFormPrinterSelect(tester);
      expect(find.textContaining('G-code'), findsNothing);
    });

    // Left over from before the server checked it; the toggle already reads
    // "Any X1C" and there is no model select to put it right with.
    testWidgets('an "any printer" job aimed at another model is saved for the '
        'one the form names', (tester) async {
      await tester.pumpWidget(
        form(
          QueueItem.fromJson({
            'id': 5,
            'position': 1,
            'status': 'pending',
            'archive_id': 77,
            'target_model': 'A1 mini',
            'sliced_for_model': 'X1C',
          }),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(pl.queueEditAnyModel('X1C')), findsOneWidget);
      await submitQueueForm(tester, edit: true);

      expect(capturedBody?['target_model'], 'X1C');
    });

    testWidgets('an "any printer" job of the same family keeps its model', (
      tester,
    ) async {
      await tester.pumpWidget(
        form(
          QueueItem.fromJson({
            'id': 5,
            'position': 1,
            'status': 'pending',
            'archive_id': 77,
            'target_model': 'P1S',
            'sliced_for_model': 'X1C',
          }),
        ),
      );
      await tester.pumpAndSettle();
      await submitQueueForm(tester, edit: true);

      expect(capturedBody?['target_model'], 'P1S');
    });

    testWidgets('Save waits for the printers before it can judge one', (
      tester,
    ) async {
      final printers = Completer<List<Printer>>();
      await tester.pumpWidget(
        queueFormScreen(
          job(printerId: 2),
          mode: QueueEditMode.edit,
          schedule: QueueScheduleType.queue,
          extra: [printerListProvider.overrideWith((ref) => printers.future)],
        ),
      );
      await tester.pump();
      expect(saveEnabled(tester), isFalse);

      printers.complete(const [p1s, mini]);
      await tester.pumpAndSettle();
      expect(saveEnabled(tester), isFalse);
    });

    // A list that cannot be read must not lock the form: the server judges.
    testWidgets('a printer list that failed leaves Save on', (tester) async {
      await tester.pumpWidget(
        queueFormScreen(
          job(),
          mode: QueueEditMode.edit,
          schedule: QueueScheduleType.queue,
          extra: [
            printerListProvider.overrideWith(
              (ref) async => throw StateError('no list'),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(saveEnabled(tester), isTrue);
    });

    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets('fits a narrow phone at text scale $scale', (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await tester.pumpWidget(form(job(printerId: 2)));
        await tester.pumpAndSettle();
        await openQueueFormPrinterSelect(tester);

        expect(tester.takeException(), isNull);
      });
    }
  });

  group('the start picker of a job with no printer', () {
    testWidgets('offers the other model off', (tester) async {
      final queue = FakeQueue([job(printerId: null)]);
      await tester.pumpWidget(
        ProviderScope(
          retry: neverRetry,
          overrides: [
            inertQueueOrder,
            queueProvider.overrideWith(() => queue),
            noServerProfileOverride,
            printerListProvider.overrideWith((ref) async => const [p1s, mini]),
            availablePrintersProvider.overrideWith(
              (ref) async => const [
                (printer: p1s, online: true, hasPlug: false),
                (printer: mini, online: true, hasPlug: false),
              ],
            ),
          ],
          child: plApp(const QueueScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, pl.queueStart));
      await tester.pumpAndSettle();

      final tile = tester.widget<ListTile>(
        find.widgetWithText(ListTile, 'Desk'),
      );
      expect(tile.enabled, isFalse);
      expect(find.text(pl.queuePrinterWrongGcode('X1C')), findsOneWidget);
      expect(
        tester
            .widget<ListTile>(find.widgetWithText(ListTile, 'Workshop'))
            .enabled,
        isTrue,
      );
    });
  });

  group('the add-files sheet', () {
    Future<List<QueueTarget?>> open(
      WidgetTester tester,
      List<String?> slicedFor,
    ) async {
      final picked = <QueueTarget?>[];
      await tester.pumpWidget(
        plApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => picked.add(
                await showQueueTargetSheet(
                  context,
                  fileCount: slicedFor.length,
                  printers: const [p1s, mini],
                  slicedFor: slicedFor,
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return picked;
    }

    bool enabled(WidgetTester tester, String title) =>
        tester.widget<ListTile>(find.widgetWithText(ListTile, title)).enabled;

    testWidgets('turns off every printer and model that cannot run one of the '
        'files', (tester) async {
      await open(tester, ['P1S', null, 'X1C']);

      expect(enabled(tester, 'Workshop'), isTrue);
      expect(enabled(tester, pl.queueEditAnyModel('P1S')), isTrue);
      expect(enabled(tester, 'Desk'), isFalse);
      expect(enabled(tester, pl.queueEditAnyModel('A1 mini')), isFalse);
      expect(enabled(tester, pl.fmQueueTargetAuto), isTrue);
    });

    testWidgets('files of two families leave only the file\'s own model', (
      tester,
    ) async {
      final picked = await open(tester, ['P1S', 'A1 mini']);

      expect(enabled(tester, 'Workshop'), isFalse);
      expect(enabled(tester, 'Desk'), isFalse);
      await tester.tap(find.widgetWithText(ListTile, 'Desk'));
      await tester.pumpAndSettle();
      expect(picked, isEmpty);
    });
  });
}
