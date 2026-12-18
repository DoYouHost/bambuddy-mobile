import 'package:bambuddy_mobile/core/models/filament_requirement.dart';
import 'package:bambuddy_mobile/core/models/plate_list.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/features/queue/queue_edit_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';
import 'queue_form_harness.dart';

/// "Force colour match" on a job for one printer (#3445), as the web saves it:
/// the tick alone asks for the file's colour, a tick over a tray the user chose
/// asks for that tray's filament.
const _requirement = [
  FilamentRequirement(slotId: 1, type: 'PLA', color: '#FF0000'),
];

// A red tray the match takes by itself, and a blue one to pick by hand.
const _status = PrinterStatus(
  id: 1,
  ams: [
    AmsUnit(
      id: 0,
      trays: [
        AmsTray(id: 0, trayType: 'PLA', trayColor: 'FF0000FF'),
        AmsTray(
          id: 1,
          trayType: 'PLA',
          trayColor: '0000FFFF',
          trayInfoIdx: 'GFA00',
        ),
      ],
    ),
  ],
);

const _second = Printer(id: 2, name: 'X2D-second', model: 'X2D');

// Close to the file's red, so the match takes it, but a spool of its own: its
// preset code gives away a request that was taken from the tray.
const _secondStatus = PrinterStatus(
  id: 2,
  ams: [
    AmsUnit(
      id: 0,
      trays: [
        AmsTray(
          id: 0,
          trayType: 'PLA',
          trayColor: 'FF1000FF',
          trayInfoIdx: 'GFA09',
        ),
      ],
    ),
  ],
);

final _twoPlates = PlateList.fromJson({
  'plates': [
    {'index': 1, 'name': 'Base', 'object_count': 1},
    {'index': 2, 'name': 'Lid', 'object_count': 1},
  ],
  'is_multi_plate': true,
  'has_gcode': true,
});

/// A job already queued on printer 1, forcing [forced] and mapped to [mapping].
QueueItem _stored({List<int>? mapping, String? forced}) => QueueItem.fromJson({
  'id': 5,
  'position': 0,
  'status': 'pending',
  'archive_id': 77,
  'printer_id': 1,
  'ams_mapping': mapping,
  'filament_overrides': forced == null
      ? null
      : [
          {
            'slot_id': 1,
            'type': 'PLA',
            'color': forced,
            'force_color_match': true,
          },
        ],
});

void main() {
  setUp(setUpQueueForm);

  Future<void> pump(
    WidgetTester tester, {
    QueueItem? edit,
    int printer = 1,
    PlateList plates = PlateList.none,
    Map<int, PrinterStatus> live = const {1: _status, 2: _secondStatus},
  }) async {
    await tester.pumpWidget(
      queueFormScreen(
        edit ??
            QueueItem.draft(
              libraryFileId: 3,
              name: 'cube.3mf',
              printerId: printer,
              slicedForModel: 'X2D',
              manualStart: true,
            ),
        mode: edit == null ? QueueEditMode.create : QueueEditMode.edit,
        schedule: QueueScheduleType.queue,
        printers: const [printerX2D, _second],
        requirements: _requirement,
        live: live,
        plates: plates,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openMapping(WidgetTester tester) =>
      tap(tester, byLogId('queue_edit.mapping'));

  Future<void> pickTray(WidgetTester tester, int option) async {
    await tap(tester, byLogIdStarting('queue_mapping.slot'));
    await tap(tester, byLogIdStarting('queue_mapping.tray_option').at(option));
  }

  Future<void> tick(WidgetTester tester) => tap(
    tester,
    find.descendant(
      of: byLogId('queue_mapping.force_color'),
      matching: find.byType(Checkbox),
    ),
  );

  Future<void> confirm(WidgetTester tester) =>
      tap(tester, byLogId('queue_mapping.confirm'));

  /// What the save sent for the one slot; null for no overrides at all.
  Map<String, dynamic>? sent() =>
      (capturedBody?['filament_overrides'] as List<dynamic>?)?.single
          as Map<String, dynamic>?;

  testWidgets('the tick alone is saved, asking for the file\'s colour', (
    tester,
  ) async {
    await pump(tester);
    await openMapping(tester);
    await tick(tester);
    await confirm(tester);
    await submitQueueForm(tester);

    expect(sent(), containsPair('color', '#FF0000'));
    expect(sent(), containsPair('force_color_match', true));
    expect(sent(), isNot(contains('tray_info_idx')));
  });

  testWidgets('a tray picked by hand is what the forced slot asks for', (
    tester,
  ) async {
    await pump(tester);
    await openMapping(tester);
    await pickTray(tester, 1);
    await tick(tester);
    await confirm(tester);
    await submitQueueForm(tester);

    expect(sent(), containsPair('color', '#0000FF'));
    expect(sent(), containsPair('tray_info_idx', 'GFA00'));
    expect(sent(), containsPair('force_color_match', true));
    expectSentAsRecorded('queue_create_forced_tray', writesOf(sentRequests));
  });

  testWidgets('a pick without the tick sends no override', (tester) async {
    await pump(tester);
    await openMapping(tester);
    await pickTray(tester, 1);
    await confirm(tester);
    await submitQueueForm(tester);

    expect(sent(), isNull);
  });

  testWidgets('closing the sheet forgets the tick and the pick', (
    tester,
  ) async {
    await pump(tester);
    await openMapping(tester);
    await pickTray(tester, 1);
    await tick(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    // Reopened: neither survived, so a tick now asks for the file's colour.
    await openMapping(tester);
    await tick(tester);
    await confirm(tester);
    await submitQueueForm(tester);

    expect(sent(), containsPair('color', '#FF0000'));
    expect(sent(), isNot(contains('tray_info_idx')));
  });

  testWidgets(
    'a saved forced job keeps its colour while its tray is the same',
    (tester) async {
      // The tray was reloaded since: the job still waits for green.
      await pump(
        tester,
        edit: _stored(mapping: [0], forced: '#00FF00'),
      );
      await submitQueueForm(tester, edit: true);

      expect(sent(), containsPair('color', '#00FF00'));
    },
  );

  testWidgets('moving a saved forced slot asks for the new tray', (
    tester,
  ) async {
    await pump(
      tester,
      edit: _stored(mapping: [0], forced: '#00FF00'),
    );
    await openMapping(tester);
    await pickTray(tester, 1);
    await confirm(tester);
    await submitQueueForm(tester, edit: true);

    expect(sent(), containsPair('color', '#0000FF'));
    expect(sent(), containsPair('force_color_match', true));
  });

  testWidgets('the tray a job was saved with counts as chosen', (tester) async {
    await pump(tester, edit: _stored(mapping: [1]));
    await openMapping(tester);
    await tick(tester);
    await confirm(tester);
    await submitQueueForm(tester, edit: true);

    expect(sent(), containsPair('color', '#0000FF'));
  });

  testWidgets('another printer drops the picks made for the first', (
    tester,
  ) async {
    await pump(
      tester,
      edit: _stored(mapping: [1], forced: '#00FF00'),
    );
    await openQueueFormPrinterSelect(tester);
    await tester.tap(find.text(_second.name).last);
    await tester.pumpAndSettle();
    // The new printer's match is nobody's choice, ticked or not.
    await openMapping(tester);
    await confirm(tester);
    await submitQueueForm(tester, edit: true);

    expect(sent(), containsPair('color', '#00FF00'));
    expect(sent(), isNot(contains('tray_info_idx')));
  });

  testWidgets('another plate drops the picks made for the first', (
    tester,
  ) async {
    await pump(tester, printer: 2, plates: _twoPlates);
    await openMapping(tester);
    await pickTray(tester, 0);
    await confirm(tester);
    // The plate row is above, out of the lazily built list.
    await tester.scrollUntilVisible(
      find.text(pl.queueEditPlateSelected(1)),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tap(tester, find.text(pl.queueEditPlateSelected(1)));
    await tap(tester, find.text(pl.queueEditPlateNamed(2, 'Lid')).last);
    await openMapping(tester);
    await tick(tester);
    await confirm(tester);
    await submitQueueForm(tester);

    expect(sent(), containsPair('color', '#FF0000'));
    expect(sent(), isNot(contains('tray_info_idx')));
  });

  testWidgets('a tray matched for the user follows the AMS until the save', (
    tester,
  ) async {
    final live = {1: _status};
    await pump(tester, live: live);
    await openMapping(tester);
    await confirm(tester);
    // The red spool moves to the second tray before the job is added.
    live[1] = const PrinterStatus(
      id: 1,
      ams: [
        AmsUnit(
          id: 0,
          trays: [
            AmsTray(id: 0, trayType: 'PLA', trayColor: '00FF00FF'),
            AmsTray(id: 1, trayType: 'PLA', trayColor: 'FF0000FF'),
          ],
        ),
      ],
    );
    await submitQueueForm(tester);

    expect(capturedBody?['ams_mapping'], [1]);
  });

  testWidgets('a tray picked by hand stays where it was put', (tester) async {
    final live = {1: _status};
    await pump(tester, live: live);
    await openMapping(tester);
    await pickTray(tester, 1);
    await confirm(tester);
    // Reopened and confirmed again: still the picked one.
    await openMapping(tester);
    await confirm(tester);
    await submitQueueForm(tester);

    expect(capturedBody?['ams_mapping'], [1]);
  });

  testWidgets('a job queued again keeps its forced colour and its tray', (
    tester,
  ) async {
    // A new job made from a stored one, as from the history.
    await tester.pumpWidget(
      queueFormScreen(
        _stored(mapping: [0], forced: '#00FF00'),
        schedule: QueueScheduleType.queue,
        requirements: _requirement,
        live: const {1: _status},
      ),
    );
    await tester.pumpAndSettle();
    await submitQueueForm(tester);

    expect(sent(), containsPair('color', '#00FF00'));
    expect(capturedBody?['ams_mapping'], [0]);
  });
}
