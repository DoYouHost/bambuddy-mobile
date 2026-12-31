import 'package:bambuddy_mobile/core/format/duration_format.dart';
import 'package:bambuddy_mobile/core/models/calibration_option.dart';
import 'package:bambuddy_mobile/core/models/filament_requirement.dart';
import 'package:bambuddy_mobile/core/models/plate_list.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/core/models/variant_group.dart';
import 'package:bambuddy_mobile/core/settings/print_options.dart';
import 'package:bambuddy_mobile/features/queue/queue_edit_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'queue_form_harness.dart';
import '../../contract/sent_writes.dart';
import '../../helpers.dart';

/// Three plates, as a 3MF sliced for a plate farm answers.
PlateList _threePlates() => PlateList.fromJson({
  'plates': [
    for (var i = 1; i <= 3; i++)
      {
        'index': i,
        'name': 'Plate $i',
        'object_count': i,
        'has_thumbnail': false,
      },
  ],
  'is_multi_plate': true,
  'has_gcode': true,
});

/// How the plate row spells plate [index] of [_threePlates].
String _plate(int index) => pl.queueEditPlateNamed(index, 'Plate $index');

/// The state the form is in after the user has been through the mapping sheet:
/// slots picked for the plate that was selected *then*.
const _mapped = QueueItem(
  id: 0,
  position: 0,
  status: 'pending',
  archiveId: 77,
  archiveName: 'cube.3mf',
  printerId: 1,
  slicedForModel: 'X2D',
  plateId: 1,
  amsMapping: [2, 0],
);

/// Red PLA in the first and third slot of AMS 0.
const _redsInSlots = PrinterStatus(
  id: 1,
  ams: [
    AmsUnit(
      id: 0,
      trays: [
        AmsTray(id: 0, trayType: 'PLA', trayColor: 'FF0000FF'),
        AmsTray(id: 2, trayType: 'PLA', trayColor: 'FF0000FF'),
      ],
    ),
  ],
);

/// Three plates of 2 h 5 min, 1 h 10 min and an unknown time.
PlateList _timedPlates() => PlateList.fromJson({
  'plates': [
    {'index': 1, 'name': 'Plate 1', 'print_time_seconds': 7500},
    {'index': 2, 'name': 'Plate 2', 'print_time_seconds': 4200},
    {'index': 3, 'name': 'Plate 3'},
  ],
});

/// The answer for a file with one plate that names no time of its own.
PlateList _onePlate() => PlateList.fromJson({
  'plates': [
    {'index': 1},
  ],
});

/// A library file whose own time is that of all its plates.
QueueItem _timedDraft({int? seconds = 21600}) => QueueItem.draft(
  libraryFileId: 5,
  name: 'organizer.gcode.3mf',
  slicedForModel: 'X2D',
  printTimeSeconds: seconds,
);

/// The header's label line with [seconds] on it, or without a time.
Finder _jobLine([int? seconds]) => find.text(
  seconds == null
      ? pl.queueEditPrintJob
      : '${pl.queueEditPrintJob} · ${formatSeconds(pl, seconds)}',
);

void main() {
  setUp(setUpQueueForm);

  testWidgets('reprint: ASAP sends insert_at_top and does not stage the item', (
    tester,
  ) async {
    await tester.pumpWidget(queueFormScreen(archiveDraft()));
    await tester.pumpAndSettle();

    await submitQueueForm(tester);

    expect(capturedBody?['archive_id'], 77);
    expect(capturedBody?['printer_id'], 1);
    expect(capturedBody?['insert_at_top'], true);
    expect(capturedBody?['manual_start'], false);
    expect(capturedBody?.containsKey('scheduled_time'), isFalse);
    expectSentAsRecorded('archive_reprint_asap', writesOf(sentRequests));
  });

  // The gap this closes: the server starts a job on `plate_id or 1`, so a
  // reprint that drops the archive's plate prints plate 1 of a multi-plate file
  // instead of the plate the archive is a record of.
  testWidgets('reprint of a multi-plate archive sends the plate it ran on', (
    tester,
  ) async {
    await tester.pumpWidget(
      queueFormScreen(archiveDraft(plateId: 3), plates: _threePlates()),
    );
    await tester.pumpAndSettle();

    expect(find.text(_plate(3)), findsOneWidget);

    await submitQueueForm(tester);

    expect(capturedBody?['plate_id'], 3);
  });

  testWidgets('a single-plate file is offered no plate to choose', (
    tester,
  ) async {
    await tester.pumpWidget(queueFormScreen(archiveDraft()));
    await tester.pumpAndSettle();

    expect(find.text(pl.queueEditPlate), findsNothing);

    await submitQueueForm(tester);

    // Absent, not null: the server's own default has to stay in charge for
    // every install that never reported a plate.
    expect(capturedBody?.containsKey('plate_id'), isFalse);
  });

  testWidgets('picking another plate sends that one and drops the mapping', (
    tester,
  ) async {
    await tester.pumpWidget(queueFormScreen(_mapped, plates: _threePlates()));
    await tester.pumpAndSettle();

    await tester.tap(find.text(_plate(1)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(_plate(2)).last);
    await tester.pumpAndSettle();

    expect(find.text(_plate(2)), findsOneWidget);

    await submitQueueForm(tester);

    expect(capturedBody?['plate_id'], 2);
    // The mapping it was pre-filled with belongs to another plate's slots, so
    // it must not ride along — an absent mapping is the server auto-matching.
    expect(capturedBody?.containsKey('ams_mapping'), isFalse);
  });

  // Guards the test above: without a plate change the same form does send the
  // mapping, so its absence there is the reset and not just an empty form.
  testWidgets('an untouched plate starts from the mapping it was opened with', (
    tester,
  ) async {
    // Matched again on save, as the web's `getMappingForPrinter`, with the
    // stored picks as manual ones — both still loaded, so both stand.
    await tester.pumpWidget(
      queueFormScreen(
        _mapped,
        plates: _threePlates(),
        requirements: const [
          FilamentRequirement(slotId: 1, type: 'PLA', color: '#FF0000'),
          FilamentRequirement(slotId: 2, type: 'PLA', color: '#FF0000'),
        ],
        live: {1: _redsInSlots},
      ),
    );
    await tester.pumpAndSettle();

    await submitQueueForm(tester);

    expect(capturedBody?['ams_mapping'], [2, 0]);
    expect(capturedBody?['plate_id'], 1);
  });

  testWidgets('a printer reporting no loaded slot gets no mapping', (
    tester,
  ) async {
    // The web sends none then, rather than one it cannot check.
    await tester.pumpWidget(queueFormScreen(_mapped, plates: _threePlates()));
    await tester.pumpAndSettle();

    await submitQueueForm(tester);

    expect(capturedBody?.containsKey('ams_mapping'), isFalse);
  });

  testWidgets('add to queue: the item is created staged and does not jump', (
    tester,
  ) async {
    await tester.pumpWidget(
      queueFormScreen(
        archiveDraft(manualStart: true),
        schedule: QueueScheduleType.queue,
      ),
    );
    await tester.pumpAndSettle();

    await submitQueueForm(tester);

    // Staged from the first moment: the scheduler will not take it until the
    // user starts it by hand — that is what closes the 06b race.
    expect(capturedBody?['manual_start'], true);
    expect(capturedBody?.containsKey('insert_at_top'), isFalse);
  });

  testWidgets('a first print: everything on except the timelapse', (
    tester,
  ) async {
    await tester.pumpWidget(queueFormScreen(archiveDraft()));
    await tester.pumpAndSettle();

    await submitQueueForm(tester);

    expect(capturedBody?['bed_levelling'], true);
    expect(capturedBody?['flow_cali'], true);
    expect(capturedBody?['vibration_cali'], true);
    expect(capturedBody?['layer_inspect'], true);
    expect(capturedBody?['timelapse'], false);
    // Offered on dual-nozzle models only — the draft is sliced_for_model X2D.
    expect(capturedBody?['nozzle_offset_cali'], true);
  });

  for (final (model, offered) in [
    ('H3C', true),
    ('P3C', true),
    ('P1S', false),
  ]) {
    testWidgets('a job sliced for $model: nozzle offset offered $offered', (
      tester,
    ) async {
      await tester.pumpWidget(
        queueFormScreen(
          archiveDraft(model: model),
          printers: [Printer(id: 1, name: model, model: model)],
        ),
      );
      await tester.pumpAndSettle();

      await submitQueueForm(tester);

      expect(capturedBody?.containsKey('nozzle_offset_cali'), offered);
    });
  }

  testWidgets('the next print starts from the options last used', (
    tester,
  ) async {
    await queueFormPrefs.setString(
      'print_options',
      const PrintOptions(
        bedLevelling: CalibrationOption.off,
        flowCali: CalibrationOption.off,
        vibrationCali: true,
        layerInspect: false,
        timelapse: true,
        nozzleOffsetCali: CalibrationOption.on,
      ).encode(),
    );

    await tester.pumpWidget(queueFormScreen(archiveDraft()));
    await tester.pumpAndSettle();
    await submitQueueForm(tester);

    expect(capturedBody?['bed_levelling'], false);
    expect(capturedBody?['flow_cali'], false);
    expect(capturedBody?['timelapse'], true);
  });

  testWidgets('a successful create remembers the toggles', (tester) async {
    await tester.pumpWidget(queueFormScreen(archiveDraft()));
    await tester.pumpAndSettle();
    await openQueueFormSection(tester, 'queue_edit.print_options_section');

    // The first switch is bed levelling (on by default).
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    await submitQueueForm(tester);

    expect(storedPrintOptions().bedLevelling, CalibrationOption.off);
    expect(storedPrintOptions().vibrationCali, true);
  });

  testWidgets('editing an item leaves the remembered options alone', (
    tester,
  ) async {
    // A change made on one item is about THAT item — otherwise a one-off
    // exception would follow the user into every print after it.
    await tester.pumpWidget(
      queueFormScreen(
        QueueItem.fromJson({
          'id': 5,
          'position': 1,
          'status': 'pending',
          'archive_id': 77,
          'printer_id': 1,
        }),
        schedule: QueueScheduleType.queue,
        mode: QueueEditMode.edit,
      ),
    );
    await tester.pumpAndSettle();
    await openQueueFormSection(tester, 'queue_edit.print_options_section');

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    await submitQueueForm(tester, edit: true);

    expect(storedPrintOptions(), PrintOptions.initial);
  });

  testWidgets('the print options on the form ride along with the POST', (
    tester,
  ) async {
    await tester.pumpWidget(queueFormScreen(archiveDraft()));
    await tester.pumpAndSettle();
    await openQueueFormSection(tester, 'queue_edit.print_options_section');

    // The first switch in the options section is bed levelling (on by default).
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    await submitQueueForm(tester);

    expect(capturedBody?['bed_levelling'], false);
    expect(capturedBody?['vibration_cali'], true);
    expect(capturedBody?['preheat_override'], 'inherit');
  });

  group('printer select', () {
    final farm = [
      for (var i = 1; i <= 20; i++)
        Printer(id: i, name: 'Farm-$i', model: 'X2D', ipAddress: '10.0.0.$i'),
    ];

    testWidgets('a farm is one field, not a tile per printer', (tester) async {
      await tester.pumpWidget(
        queueFormScreen(archiveDraft(printerId: 3), printers: farm),
      );
      await tester.pumpAndSettle();

      expect(byLogId('queue_edit.printer'), findsNothing);
      expect(find.text('Farm-3'), findsOneWidget);
    });

    testWidgets('typing narrows the list and the pick is what is sent', (
      tester,
    ) async {
      await tester.pumpWidget(
        queueFormScreen(archiveDraft(printerId: 3), printers: farm),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.descendant(
          of: byLogId('queue_edit.printer_select'),
          matching: find.byType(TextField),
        ),
        'Farm-17',
      );
      await tester.pumpAndSettle();
      expect(byLogId('queue_edit.printer'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: byLogId('queue_edit.printer'),
          matching: find.text('Farm-17'),
        ),
      );
      await tester.pumpAndSettle();
      await submitQueueForm(tester);

      expect(capturedBody?['printer_id'], 17);
    });
  });

  group('any-printer target', () {
    const lab = [
      Printer(id: 1, name: 'Alpha', model: 'X1C', location: 'Lab'),
      Printer(id: 2, name: 'Beta', model: 'P1S', location: 'Garage'),
      Printer(id: 3, name: 'Gamma', model: 'X1C', location: 'Garage'),
    ];

    /// Opens the select tagged [id] by its arrow and takes the row showing [text].
    Future<void> pick(WidgetTester tester, String id, String text) async {
      final arrow = find.descendant(
        of: byLogId(id),
        matching: find.byIcon(Icons.arrow_drop_down),
      );
      await tester.ensureVisible(arrow);
      await tester.tap(arrow);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: byLogId('$id.option'), matching: find.text(text)),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('the model and the location picked are what is sent', (
      tester,
    ) async {
      await tester.pumpWidget(
        queueFormScreen(
          const QueueItem(
            id: 0,
            position: 0,
            status: 'pending',
            archiveId: 77,
            archiveName: 'cube.3mf',
          ),
          printers: lab,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(pl.queueEditAnyModelGeneric));
      await tester.pumpAndSettle();
      await pick(tester, 'queue_edit.target_model', 'X1C');
      await pick(tester, 'queue_edit.target_location', 'Garage');
      await submitQueueForm(tester);

      expect(capturedBody?['target_model'], 'X1C');
      expect(capturedBody?['target_location'], 'Garage');
      expect(capturedBody?.containsKey('printer_id'), isFalse);
    });
  });

  testWidgets('each section on the form has its own edge colour', (
    tester,
  ) async {
    usePhoneWindow(tester, dp: 3000);
    await tester.pumpWidget(queueFormScreen(archiveDraft()));
    await tester.pumpAndSettle();

    final stripes = [
      for (final paint in tester.widgetList<CustomPaint>(
        find.byType(CustomPaint),
      ))
        if (paint.key case ValueKey<Color>(:final value)) value,
    ];

    // Target, filament, options, preheat and schedule on a plain create.
    expect(stripes.length, greaterThanOrEqualTo(5));
    expect(stripes.toSet().length, stripes.length);
  });

  group('folded sections', () {
    const options = 'queue_edit.print_options_section';
    const preheat = 'queue_edit.preheat_section';

    testWidgets('print options and preheat start closed', (tester) async {
      await tester.pumpWidget(queueFormScreen(archiveDraft()));
      await tester.pumpAndSettle();

      expect(find.text(pl.queueOptTimelapse), findsNothing);
      expect(find.text(pl.queueEditPreheatDesc), findsNothing);
      expect(find.text(pl.queueEditPrintOptions.toUpperCase()), findsOneWidget);
      expect(find.text(pl.queueEditPreheat.toUpperCase()), findsOneWidget);
    });

    testWidgets('the header opens and closes its own section only', (
      tester,
    ) async {
      await tester.pumpWidget(queueFormScreen(archiveDraft()));
      await tester.pumpAndSettle();

      await openQueueFormSection(tester, options);
      expect(find.text(pl.queueOptTimelapse), findsOneWidget);
      expect(find.text(pl.queueEditPreheatDesc), findsNothing);

      await openQueueFormSection(tester, options);
      expect(find.text(pl.queueOptTimelapse), findsNothing);

      await openQueueFormSection(tester, preheat);
      expect(find.text(pl.queueEditPreheatDesc), findsOneWidget);
    });

    testWidgets('a closed section still sends what was set in it', (
      tester,
    ) async {
      await tester.pumpWidget(queueFormScreen(archiveDraft()));
      await tester.pumpAndSettle();

      await openQueueFormSection(tester, options);
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      await openQueueFormSection(tester, options);
      await submitQueueForm(tester);

      expect(capturedBody?['bed_levelling'], false);
    });
  });

  testWidgets('the filled action fits the bar at a large text size', (
    tester,
  ) async {
    // The pill in the app bar has 56 px of height to work with — at a larger
    // text size it grows, so an overflow would stay silent until the first
    // report.
    tester.platformDispatcher.textScaleFactorTestValue = testTextScales.first;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(queueFormScreen(archiveDraft()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      find.widgetWithText(FilledButton, pl.queueCreateSubmit),
      findsOneWidget,
    );
  });

  testWidgets('with no printer chosen nothing reaches the server', (
    tester,
  ) async {
    await tester.pumpWidget(queueFormScreen(archiveDraft(printerId: null)));
    await tester.pumpAndSettle();

    await submitQueueForm(tester);

    expect(capturedBody, isNull);
    expect(find.text(pl.queueEditNoPrinter), findsOneWidget);
  });

  group('auto-print G-code injection', () {
    final label = pl.queueEditGcodeInjection;

    /// The flags sit at the bottom of a long form, so they must be scrolled to
    /// before a finder can see them at all — "Power off" is the last row that is
    /// always there, which makes it the anchor.
    Future<void> revealFlags(WidgetTester tester) async {
      await tester.dragUntilVisible(
        find.text(pl.queueEditPowerOff),
        find.byType(ListView),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tapInjection(WidgetTester tester) async {
      await revealFlags(tester);
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    /// The options blob a plate-swap user ends up with: injection remembered ON.
    Future<void> rememberInjection() => queueFormPrefs.setString(
      'print_options',
      const PrintOptions(
        bedLevelling: CalibrationOption.on,
        flowCali: CalibrationOption.on,
        vibrationCali: true,
        layerInspect: true,
        timelapse: false,
        nozzleOffsetCali: CalibrationOption.on,
        gcodeInjection: true,
      ).encode(),
    );

    testWidgets('a server with no snippets does not offer the option', (
      tester,
    ) async {
      await tester.pumpWidget(queueFormScreen(archiveDraft()));
      await tester.pumpAndSettle();
      await revealFlags(tester);

      expect(find.text(label), findsNothing);

      await submitQueueForm(tester);

      expect(
        capturedBody?.containsKey('gcode_injection'),
        isFalse,
        reason: 'without snippets the flag is inert anyway',
      );
    });

    testWidgets('the ticked option rides with the POST', (tester) async {
      await tester.pumpWidget(
        queueFormScreen(archiveDraft(), snippets: {'X2D'}),
      );
      await tester.pumpAndSettle();

      await tapInjection(tester);
      await submitQueueForm(tester);

      expect(capturedBody?['gcode_injection'], true);
      expect(
        storedPrintOptions().gcodeInjection,
        isTrue,
        reason: 'a plate-swap rig needs this on every print',
      );
    });

    testWidgets('a remembered option starts ticked', (tester) async {
      await rememberInjection();

      await tester.pumpWidget(
        queueFormScreen(archiveDraft(), snippets: {'X2D'}),
      );
      await tester.pumpAndSettle();
      await submitQueueForm(tester);

      expect(capturedBody?['gcode_injection'], true);
    });

    testWidgets(
      'a remembered option does not reach a server with no snippets',
      (tester) async {
        // Server without snippets: the flag must not ship at all, otherwise a
        // remembered ON keeps asking for an injection nobody configured.
        await rememberInjection();

        await tester.pumpWidget(queueFormScreen(archiveDraft()));
        await tester.pumpAndSettle();
        await submitQueueForm(tester);

        expect(capturedBody?.containsKey('gcode_injection'), isFalse);
      },
    );

    testWidgets(
      'a target model with no snippet says nothing will be injected',
      (tester) async {
        // Snippets exist, but for another model — the scheduler prints the file
        // untouched and says so only in its own log.
        await tester.pumpWidget(
          queueFormScreen(archiveDraft(), snippets: {'A1 mini'}),
        );
        await tester.pumpAndSettle();
        await revealFlags(tester);

        expect(
          find.text(pl.queueEditGcodeInjectionNoSnippet('X2D')),
          findsNothing,
          reason: 'an unticked option has nothing to warn about',
        );

        await tapInjection(tester);

        expect(
          find.text(pl.queueEditGcodeInjectionNoSnippet('X2D')),
          findsAtLeastNWidgets(1),
        );
      },
    );

    testWidgets('the warning is where the printer is chosen, without scrolling', (
      tester,
    ) async {
      // The reported hole: someone who only comes in to change the printer never
      // reaches the checkbox at the bottom, so the note has to be where the
      // choice is made.
      await rememberInjection();

      await tester.pumpWidget(
        queueFormScreen(archiveDraft(), snippets: {'A1 mini'}),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(pl.queueEditGcodeInjectionNoSnippet('X2D')),
        findsOneWidget,
        reason: 'the Target section is on the first screen of the form',
      );
    });

    testWidgets('the warning is read out once, not once per copy', (
      tester,
    ) async {
      // The same sentence is deliberately shown twice — next to the checkbox
      // and up in the target section. Marking both as live regions would read
      // it out twice in a row, so only the one that answers the tap does.
      final handle = tester.ensureSemantics();
      await rememberInjection();

      await tester.pumpWidget(
        queueFormScreen(archiveDraft(), snippets: {'A1 mini'}),
      );
      await tester.pumpAndSettle();
      await revealFlags(tester);

      final sentence = find.text(pl.queueEditGcodeInjectionNoSnippet('X2D'));
      expect(sentence, findsWidgets);
      expect(
        find.ancestor(
          of: sentence,
          matching: find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.liveRegion == true,
          ),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('editing without snippets does not rewrite the stored flag', (
      tester,
    ) async {
      await tester.pumpWidget(
        queueFormScreen(
          QueueItem.fromJson({
            'id': 5,
            'position': 1,
            'status': 'pending',
            'archive_id': 77,
            'printer_id': 1,
            'gcode_injection': true,
          }),
          schedule: QueueScheduleType.queue,
          mode: QueueEditMode.edit,
        ),
      );
      await tester.pumpAndSettle();

      await submitQueueForm(tester, edit: true);

      expect(
        capturedBody?.containsKey('gcode_injection'),
        isFalse,
        reason: 'checkbox off screen — the server value must not be cleared',
      );
    });
  });

  group('tri-state calibrations', () {
    /// The item the edit tests start from: stored `auto` on bed levelling, which
    /// is the value a two-state form must not quietly rewrite.
    QueueItem storedAuto() => QueueItem.fromJson({
      'id': 5,
      'position': 1,
      'status': 'pending',
      'archive_id': 77,
      'printer_id': 1,
      'sliced_for_model': 'X2D',
      'bed_levelling': 'auto',
      'flow_cali': 'on',
      'nozzle_offset_cali': 'auto',
    });

    testWidgets('an older server does not offer the Auto position', (
      tester,
    ) async {
      await tester.pumpWidget(queueFormScreen(archiveDraft()));
      await tester.pumpAndSettle();
      await openQueueFormSection(tester, 'queue_edit.print_options_section');

      expect(
        find.text(pl.commonAuto),
        findsNothing,
        reason: 'the server has nowhere to store auto — do not promise it',
      );
      expect(find.byType(Switch), isNot(findsNothing));
    });

    testWidgets('a 1.2.5 server offers Auto / On / Off', (tester) async {
      await tester.pumpWidget(queueFormScreen(archiveDraft(), triState: true));
      await tester.pumpAndSettle();
      await openQueueFormSection(tester, 'queue_edit.print_options_section');

      // Three calibration fields on screen (levelling, flow, nozzle offset).
      expect(find.text(pl.commonAuto), findsNWidgets(3));
    });

    testWidgets('a chosen Auto reaches the server as auto', (tester) async {
      await tester.pumpWidget(queueFormScreen(archiveDraft(), triState: true));
      await tester.pumpAndSettle();
      await openQueueFormSection(tester, 'queue_edit.print_options_section');

      await tester.tap(find.text(pl.commonAuto).first);
      await tester.pumpAndSettle();
      await submitQueueForm(tester);

      expect(capturedBody?['bed_levelling'], 'auto');
    });

    testWidgets('a chosen Auto is remembered for the next print', (
      tester,
    ) async {
      // The tri-state is remembered by the same mechanism as the switches: `on`
      // to start with for anyone who never configured it, then whatever they
      // last picked. The serialization itself is covered by print_options_test;
      // what matters here is that the form really saves it.
      await tester.pumpWidget(queueFormScreen(archiveDraft(), triState: true));
      await tester.pumpAndSettle();
      await openQueueFormSection(tester, 'queue_edit.print_options_section');

      await tester.tap(find.text(pl.commonAuto).first);
      await tester.pumpAndSettle();
      await submitQueueForm(tester);

      expect(storedPrintOptions().bedLevelling, CalibrationOption.auto);
      expect(
        storedPrintOptions().flowCali,
        CalibrationOption.on,
        reason: 'what was untouched stays what it was',
      );
    });

    testWidgets('the next print starts from the remembered Auto', (
      tester,
    ) async {
      await queueFormPrefs.setString(
        'print_options',
        const PrintOptions(
          bedLevelling: CalibrationOption.auto,
          flowCali: CalibrationOption.on,
          vibrationCali: true,
          layerInspect: true,
          timelapse: false,
          nozzleOffsetCali: CalibrationOption.auto,
        ).encode(),
      );

      await tester.pumpWidget(queueFormScreen(archiveDraft(), triState: true));
      await tester.pumpAndSettle();
      await submitQueueForm(tester);

      // Without touching a single option: what was remembered goes to the server.
      expect(capturedBody?['bed_levelling'], 'auto');
      expect(capturedBody?['nozzle_offset_cali'], 'auto');
      expect(
        capturedBody?['flow_cali'],
        true,
        reason: 'on travels as a boolean — every server generation reads it',
      );
    });

    testWidgets('a remembered Auto on an old server: the screen does not lie', (
      tester,
    ) async {
      // The only way `auto` reaches an old server: chosen on a newer one and
      // remembered, then the app pointed at an older one. The form then draws a
      // two-state switch in the ON position, and ON is what has to be saved.
      // Before this the key dropped out of the body, and the server's default
      // for `flow_cali` is `false` — the user saw on and got off.
      await queueFormPrefs.setString(
        'print_options',
        const PrintOptions(
          bedLevelling: CalibrationOption.auto,
          flowCali: CalibrationOption.auto,
          vibrationCali: true,
          layerInspect: true,
          timelapse: false,
          nozzleOffsetCali: CalibrationOption.auto,
        ).encode(),
      );

      await tester.pumpWidget(queueFormScreen(archiveDraft()));
      await tester.pumpAndSettle();
      await openQueueFormSection(tester, 'queue_edit.print_options_section');

      expect(
        find.text(pl.commonAuto),
        findsNothing,
        reason: 'old server — there is no third state',
      );
      expect(
        tester.widgetList<Switch>(find.byType(Switch)).first.value,
        isTrue,
        reason: 'auto draws as on',
      );

      await submitQueueForm(tester);

      expect(capturedBody?['bed_levelling'], true);
      expect(
        capturedBody?['flow_cali'],
        true,
        reason: 'this is the point: the switch says on, so on is what is sent',
      );
      expect(capturedBody?['nozzle_offset_cali'], true);
    });

    testWidgets('an untouched auto is not overwritten on edit', (tester) async {
      // A two-state form draws auto as ON. Sending that back as `true` would
      // rewrite the user's auto as on — a field they never touched must not be
      // sent at all.
      await tester.pumpWidget(
        queueFormScreen(
          storedAuto(),
          schedule: QueueScheduleType.queue,
          mode: QueueEditMode.edit,
        ),
      );
      await tester.pumpAndSettle();

      await submitQueueForm(tester, edit: true);

      expect(capturedBody?.containsKey('bed_levelling'), isFalse);
      expect(capturedBody?.containsKey('nozzle_offset_cali'), isFalse);
      expect(
        capturedBody?.containsKey('flow_cali'),
        isFalse,
        reason: 'on is untouched too',
      );
    });

    testWidgets('a changed field is sent as usual', (tester) async {
      await tester.pumpWidget(
        queueFormScreen(
          storedAuto(),
          schedule: QueueScheduleType.queue,
          mode: QueueEditMode.edit,
        ),
      );
      await tester.pumpAndSettle();
      await openQueueFormSection(tester, 'queue_edit.print_options_section');

      // The first switch is bed levelling — auto draws as ON, so tapping it
      // sets off.
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      await submitQueueForm(tester, edit: true);

      expect(capturedBody?['bed_levelling'], false);
      expect(capturedBody?.containsKey('flow_cali'), isFalse);
    });
  });

  group('the time in the header', () {
    testWidgets('is the picked plate\'s, never the sum of the file', (
      tester,
    ) async {
      await tester.pumpWidget(
        queueFormScreen(_timedDraft(), plates: _timedPlates()),
      );
      await tester.pumpAndSettle();
      expect(_jobLine(7500), findsOneWidget, reason: 'opens on plate 1');

      for (final (from, to, line) in [
        (pl.queueEditPlateSelected(1), 2, _jobLine(4200)),
        (_plate(2), 3, _jobLine()),
        (_plate(3), 1, _jobLine(7500)),
      ]) {
        await tester.tap(find.text(from));
        await tester.pumpAndSettle();
        await tester.tap(find.text(_plate(to)).last);
        await tester.pumpAndSettle();
        expect(line, findsOneWidget, reason: 'plate $to');
      }
    });

    testWidgets('is the file\'s own when it has one plate', (tester) async {
      await tester.pumpWidget(
        queueFormScreen(_timedDraft(seconds: 5040), plates: _onePlate()),
      );
      await tester.pumpAndSettle();
      expect(_jobLine(5040), findsOneWidget);
    });

    testWidgets('waits for the plates instead of showing the sum', (
      tester,
    ) async {
      await tester.pumpWidget(
        queueFormScreen(
          _timedDraft(),
          plates: _timedPlates(),
          platesDelay: const Duration(seconds: 1),
        ),
      );
      await tester.pump();
      expect(_jobLine(), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(_jobLine(7500), findsOneWidget);
    });

    testWidgets('stays away when the plates cannot be read or time is zero', (
      tester,
    ) async {
      await tester.pumpWidget(queueFormScreen(_timedDraft()));
      await tester.pumpAndSettle();
      expect(_jobLine(), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        queueFormScreen(_timedDraft(seconds: 0), plates: _onePlate()),
      );
      await tester.pumpAndSettle();
      expect(_jobLine(), findsOneWidget);
    });

    testWidgets('of a job with versions is the server\'s own', (tester) async {
      await tester.pumpWidget(
        queueFormScreen(
          const QueueItem(
            id: 5,
            position: 0,
            status: 'pending',
            libraryFileId: 5,
            printTimeSeconds: 9000,
            variants: [
              PrintVariant(
                libraryFileId: 5,
                targetModel: 'X2D',
                filename: 'a.gcode.3mf',
                position: 0,
                printTimeSeconds: 9000,
              ),
              PrintVariant(
                libraryFileId: 6,
                targetModel: 'P1S',
                filename: 'b.gcode.3mf',
                position: 1,
                printTimeSeconds: 4200,
              ),
            ],
          ),
          mode: QueueEditMode.edit,
          plates: _timedPlates(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          '${pl.queueEditPrintJob} · '
          '${pl.queueTimeUpTo(formatSeconds(pl, 9000))}',
        ),
        findsOneWidget,
      );
    });

    for (final scale in [1.0, ...testTextScales]) {
      testWidgets('adds no height at text scale $scale', (tester) async {
        useLogicalWindow(tester, const Size(360, 780));
        Future<double> nameTop(int? seconds) async {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(
            queueFormScreen(
              _timedDraft(seconds: seconds),
              plates: _onePlate(),
              textScale: scale,
            ),
          );
          await tester.pumpAndSettle();
          expect(_jobLine(seconds), findsOneWidget);
          return tester.getTopLeft(find.text('organizer.gcode.3mf')).dy;
        }

        final without = await nameTop(null);
        expect(await nameTop(45900), lessThanOrEqualTo(without));
      });
    }
  });
}
