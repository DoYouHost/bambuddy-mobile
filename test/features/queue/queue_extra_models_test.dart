import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/features/queue/queue_edit_screen.dart';
import 'package:bambuddy_mobile/features/queue/queue_form_parts.dart';
import 'package:bambuddy_mobile/features/queue/queue_item_view.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';
import 'queue_form_harness.dart';

/// "Also print on" (#2590) and the printer list's location filter.
const _printers = [
  Printer(id: 1, name: 'Carbon', model: 'X1C', location: 'Attic'),
  Printer(
    id: 2,
    name: 'Workshop',
    model: 'P1S',
    location: 'Cellar',
    ipAddress: '10.0.0.44',
  ),
  Printer(id: 3, name: 'Spare', model: 'P1P', isActive: false),
  Printer(id: 4, name: 'Mini', model: 'A1 mini'),
];

void main() {
  setUp(setUpQueueForm);

  final draft = QueueItem.draft(
    libraryFileId: 77,
    name: 'cube.3mf',
    printerId: 1,
    slicedForModel: 'X1C',
  );

  QueueItem stored(List<String> extras) => QueueItem.fromJson({
    'id': 5,
    'position': 1,
    'status': 'pending',
    'archive_id': 77,
    'target_model': 'X1C',
    'sliced_for_model': 'X1C',
    'extra_target_models': extras,
  });

  Future<void> open(
    WidgetTester tester,
    QueueItem item, {
    bool edit = false,
    bool served = true,
    double textScale = 1,
  }) async {
    usePhoneWindow(tester, dp: 3000);
    await tester.pumpWidget(
      queueFormScreen(
        item,
        schedule: QueueScheduleType.queue,
        mode: edit ? QueueEditMode.edit : QueueEditMode.create,
        printers: _printers,
        textScale: textScale,
        extra: [queueExtraModelsProvider.overrideWithValue(AsyncData(served))],
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> anyModel(WidgetTester tester) async {
    await tester.tap(find.text(pl.queueEditAnyModel('X1C')));
    await tester.pumpAndSettle();
  }

  Finder chip(String model) => find.widgetWithText(FilterChip, model);

  Future<void> tapChip(WidgetTester tester, String model) async {
    await tester.tap(chip(model));
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.byType(QueueSubmitAction));
    await tester.pumpAndSettle();
  }

  Map<String, dynamic> written() =>
      writesOf(sentRequests).single.body! as Map<String, dynamic>;

  testWidgets('a new job takes the ticked models of the family', (
    tester,
  ) async {
    await open(tester, draft);
    expect(find.byType(FilterChip), findsNothing, reason: 'a named printer');

    await anyModel(tester);
    // The P1P has no active printer and the A1 mini is another family.
    expect(find.byType(FilterChip), findsOneWidget);
    await tapChip(tester, 'P1S');
    await save(tester);

    expect(written()['extra_target_models'], ['P1S']);
    expectSentAsRecorded('queue_extra_models', writesOf(sentRequests));
  });

  testWidgets('a server without the field is offered no chips', (tester) async {
    await open(tester, draft, served: false);
    await anyModel(tester);

    expect(find.byType(FilterChip), findsNothing);
    await save(tester);
    expect(written(), isNot(contains('extra_target_models')));
  });

  testWidgets('a job\'s own models are ticked, and left alone when unchanged', (
    tester,
  ) async {
    await open(tester, stored(['P1S']), edit: true);
    expect(tester.widget<FilterChip>(chip('P1S')).selected, isTrue);

    await save(tester);
    expect(written(), isNot(contains('extra_target_models')));
  });

  testWidgets('unticking the last model clears the list', (tester) async {
    await open(tester, stored(['P1S']), edit: true);
    await tapChip(tester, 'P1S');
    await save(tester);

    expect(written()['extra_target_models'], isEmpty);
  });

  testWidgets('a trip through the printer list forgets the ticks', (
    tester,
  ) async {
    await open(tester, stored(['P1S']), edit: true);
    await tester.tap(find.text(pl.queueEditSpecificPrinter));
    await tester.pumpAndSettle();
    await anyModel(tester);

    expect(tester.widget<FilterChip>(chip('P1S')).selected, isFalse);
  });

  testWidgets('a model with no chip survives the same trip', (tester) async {
    // The P1P's only printer is inactive.
    await open(tester, stored(['P1P']), edit: true);
    await tester.tap(find.text(pl.queueEditSpecificPrinter));
    await tester.pumpAndSettle();
    await anyModel(tester);
    await save(tester);

    expect(written(), isNot(contains('extra_target_models')));
  });

  testWidgets('the location filter narrows the printers, keeping the picked', (
    tester,
  ) async {
    await open(tester, draft);
    Iterable<int> listed() => tester
        .widget<DropdownMenu<int>>(find.byType(DropdownMenu<int>))
        .dropdownMenuEntries
        .map((e) => e.value);
    expect(listed(), [1, 2, 3, 4]);

    await tester.tap(byLogId('queue_edit.printer_location'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cellar').last);
    await tester.pumpAndSettle();

    expect(listed(), [1, 2]);
  });

  testWidgets('typing finds a printer by its model or IP', (tester) async {
    await open(tester, draft);
    final field = find.descendant(
      of: byLogId('queue_edit.printer_select'),
      matching: find.byType(TextField),
    );
    await tester.tap(field);
    await tester.pumpAndSettle();

    for (final typed in ['p1s', '0.0.44']) {
      await tester.enterText(field, typed);
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        find.widgetWithText(MenuItemButton, 'Workshop').hitTestable(),
        findsOneWidget,
        reason: typed,
      );
      expect(
        find.widgetWithText(MenuItemButton, 'Carbon').hitTestable(),
        findsNothing,
        reason: typed,
      );
    }
  });

  for (final scale in testTextScales) {
    testWidgets('the chips and the filter fit at ${scale * 100}% text', (
      tester,
    ) async {
      await open(tester, draft, textScale: scale);
      expect(tester.takeException(), isNull);
      await anyModel(tester);
      await tapChip(tester, 'P1S');
      expect(tester.takeException(), isNull);
    });
  }

  test('a queue row names every model the job may run on', () {
    expect(
      queueTargetLabel(pl, stored(['P1S'])),
      pl.queueEditAnyModel('X1C / P1S'),
    );
  });
}
