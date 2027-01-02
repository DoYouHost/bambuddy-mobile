import 'dart:async';

import 'package:bambuddy_mobile/core/ams/color_names.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/features/common/color_catalog.dart';
import 'package:bambuddy_mobile/core/models/available_filament.dart';
import 'package:bambuddy_mobile/core/models/filament_requirement.dart';
import 'package:bambuddy_mobile/core/models/inventory_filament.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/orders/orders_providers.dart';
import 'package:bambuddy_mobile/features/queue/queue_edit_screen.dart';
import 'package:bambuddy_mobile/features/slicer/slice_providers.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';
import 'queue_form_harness.dart';

/// The filament override with the inventory's colours (#3590), as a user meets
/// it: pick a colour from the shelf, read what is left, send the job.

const _brown = InventoryFilament(
  type: 'PLA',
  color: '#8B4513',
  trayInfoIdx: 'GFA00',
  subtype: 'Basic',
  colorName: 'Earth Brown',
  spoolCount: 2,
  remainingGrams: 350,
);
const _green = InventoryFilament(
  type: 'PLA',
  color: '#2E8B57',
  subtype: 'Silk',
  colorName: 'Jade',
);

class _Printers extends PrintersRepository {
  _Printers() : super(Dio());

  int asked = 0;

  /// How long the printer takes to say what it holds.
  Duration statusDelay = Duration.zero;

  @override
  Future<List<InventoryFilament>> fetchInventoryFilaments() async {
    asked++;
    return const [_brown, _green];
  }

  @override
  Future<List<Printer>> fetchPrinters() async => const [];

  @override
  Future<PrinterStatus?> fetchStatus(int printerId) async {
    await Future<void>.delayed(statusDelay);
    return const PrinterStatus(
      id: 1,
      ams: [
        AmsUnit(
          id: 0,
          trays: [AmsTray(id: 0, trayType: 'PLA', trayColor: 'FF0000FF')],
        ),
      ],
    );
  }

  @override
  Future<SlotInventory> fetchInventoryRemain(int printerId) async =>
      (grams: const <int, double>{}, spools: const <int, SlotSpool>{});
}

const _brownOption = 'Basic PLA (Earth Brown)';
const _greenOption = 'Silk PLA (Jade)';

void main() {
  late _Printers printers;

  setUp(() async {
    await setUpQueueForm();
    printers = _Printers();
  });

  Future<void> open(
    WidgetTester tester, {
    bool offered = true,
    QueueItem? item,
    double textScale = 1,
    bool anyFile = false,
    String slotType = 'PLA',
    String? slotVariant,
    int? slotNozzle,
    String slotColor = '#FF0000',
    Completer<void>? file,
    bool fileFails = false,
    Completer<void>? flags,
    List<Override> extra = const [],
    List<AvailableFilament> loaded = const [
      AvailableFilament(
        type: 'PLA',
        color: '#FFFFFF',
        traySubBrands: 'PLA Basic',
      ),
    ],
  }) async {
    usePhoneWindow(tester, dp: 3200);
    await tester.pumpWidget(
      queueFormScreen(
        item ??
            (anyFile
                ? QueueItem.draft(archiveId: 77, name: 'cube.3mf')
                : archiveDraft(printerId: null)),
        printers: const [
          Printer(id: 1, name: 'Left', model: 'X2D'),
          Printer(id: 2, name: 'Right', model: 'P1S'),
        ],
        schedule: QueueScheduleType.queue,
        mode: item == null ? QueueEditMode.create : QueueEditMode.edit,
        requirements: [
          FilamentRequirement(
            slotId: 1,
            type: slotType,
            color: slotColor,
            trayInfoIdx: slotVariant,
            nozzleId: slotNozzle,
            usedGrams: 100,
          ),
        ],
        availableFilaments: loaded,
        extra: [
          serverUiFlagsProvider.overrideWith((ref) async {
            await flags?.future;
            return {'filament_override_inventory': offered};
          }),
          printersRepositoryProvider.overrideWithValue(printers),
          // The server that has a copies stepper.
          batchListingProvider.overrideWithValue(const AsyncData(true)),
          batchOrdersProvider.overrideWithValue(const AsyncData(false)),
          ...extra,
          if (file != null)
            printRequirementsProvider.overrideWith((ref, arg) async {
              await file.future;
              if (fileFails) {
                throw const ApiException(AppErrorCode.serverUnreachable);
              }
              return [
                FilamentRequirement(
                  slotId: 2,
                  type: 'PLA',
                  color: '#FF0000',
                  usedGrams: 100,
                ),
              ];
            }),
        ],
        textScale: textScale,
      ),
    );
    // A file still being read keeps a spinner turning, which never settles.
    if (file != null || flags != null) {
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      return;
    }
    await tester.pumpAndSettle();
    // "Any X2D": the override belongs to a job for any printer of the model.
    if (item == null) {
      await tester.tap(
        anyFile
            ? find.text(pl.queueEditAnyModelGeneric)
            : find.text(pl.queueEditAnyModel('X2D')),
      );
      await tester.pumpAndSettle();
    }
  }

  Future<void> openList(WidgetTester tester) async {
    await tester.ensureVisible(byLogId('queue_edit.picker').first);
    await tester.tap(byLogId('queue_edit.picker').first);
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String label) async {
    await openList(tester);
    await tester.tap(find.textContaining(label).last);
    await tester.pumpAndSettle();
  }

  Finder box() => find.descendant(
    of: find.ancestor(
      of: find.text(pl.queueEditForceColorMatch),
      matching: find.byType(Row),
    ),
    matching: find.byType(Checkbox),
  );

  bool ticked(WidgetTester tester) => tester.widget<Checkbox>(box()).value!;

  Future<Map<String, dynamic>> send(
    WidgetTester tester, {
    bool edit = false,
  }) async {
    await submitQueueForm(tester, edit: edit);
    return (capturedBody!['filament_overrides'] as List<dynamic>).single
        as Map<String, dynamic>;
  }

  for (final scale in testTextScales) {
    testWidgets('the list shows the shelf under its own heading, at $scale', (
      tester,
    ) async {
      await open(tester, textScale: scale);

      await openList(tester);

      expect(
        find.text(pl.queueOverrideGroupLoaded.toUpperCase()),
        findsOneWidget,
      );
      expect(
        find.text(pl.queueOverrideGroupInventory.toUpperCase()),
        findsOneWidget,
      );
      expect(find.text('${pl.queueStockSpools(2)} · 350 g'), findsOneWidget);
      expect(find.text(pl.queueStockNone), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a pick from the shelf asks for that colour and variant', (
    tester,
  ) async {
    await open(tester);

    await choose(tester, _brownOption);

    expect(ticked(tester), isTrue);
    final sent = await send(tester);
    expect(sent['color'], '#8B4513');
    expect(sent['color_name'], 'Earth Brown');
    expect(sent['tray_info_idx'], 'GFA00');
    expect(sent['force_color_match'], isTrue);
    // Replayed by `inventory_colours_contract_test.dart`.
    expectSentAsRecorded('queue_inventory_override', writesOf(sentRequests));
  });

  testWidgets('a loaded colour takes the tick the shelf put there', (
    tester,
  ) async {
    await open(tester);
    await choose(tester, _brownOption);

    await choose(tester, 'PLA Basic (');

    expect(ticked(tester), isFalse);
    final sent = await send(tester);
    expect(sent['color'], '#FFFFFF');
    expect(sent.containsKey('tray_info_idx'), isFalse);
    expect(sent['force_color_match'], isFalse);
  });

  testWidgets('a tick the user made survives a change of mind', (tester) async {
    await open(tester);
    await tester.ensureVisible(box());
    await tester.tap(box());
    await tester.pumpAndSettle();

    await choose(tester, _brownOption);
    await choose(tester, 'PLA Basic (');

    expect(ticked(tester), isTrue);
  });

  testWidgets('nothing left says so, and that the job waits while forced', (
    tester,
  ) async {
    await open(tester);

    await choose(tester, _greenOption);
    expect(
      find.text('${pl.queueStockNoneWarning} ${pl.queueStockNoneWaits}'),
      findsOneWidget,
    );

    await tester.tap(box());
    await tester.pumpAndSettle();
    expect(find.text(pl.queueStockNoneWarning), findsOneWidget);
  });

  testWidgets('not enough for every copy says how much is missing', (
    tester,
  ) async {
    await open(tester);
    await choose(tester, _brownOption);
    expect(find.text(pl.queueStockShortWarning(400, 350)), findsNothing);

    for (var i = 0; i < 3; i++) {
      await tester.ensureVisible(byLogId('queue_edit.copies_up'));
      await tester.tap(byLogId('queue_edit.copies_up'));
      await tester.pumpAndSettle();
    }

    expect(find.text(pl.queueStockShortWarning(400, 350)), findsOneWidget);
  });

  testWidgets('switched off, the list is the loaded one and nothing is asked', (
    tester,
  ) async {
    await open(tester, offered: false);

    await openList(tester);

    expect(find.text(pl.queueOverrideGroupLoaded.toUpperCase()), findsNothing);
    expect(find.text('PLA Basic'), findsOneWidget);
    expect(find.textContaining('Earth Brown'), findsNothing);
    expect(printers.asked, 0);
  });

  Future<void> changeModel(WidgetTester tester, String model) async {
    final arrow = find.descendant(
      of: byLogId('queue_edit.target_model'),
      matching: find.byIcon(Icons.arrow_drop_down),
    );
    await tester.ensureVisible(arrow);
    await tester.tap(arrow);
    await tester.pumpAndSettle();
    await tester.tap(find.text(model).last);
    await tester.pumpAndSettle();
  }

  testWidgets('another model drops the picks, and the tick the shelf set', (
    tester,
  ) async {
    await open(tester, anyFile: true);
    await choose(tester, _brownOption);

    // The form starts at P1S, the first model by name.
    await changeModel(tester, 'X2D');

    expect(find.textContaining('Earth Brown'), findsNothing);
    expect(ticked(tester), isFalse);
  });

  testWidgets('but a tick the user made stays', (tester) async {
    await open(tester, anyFile: true);
    await tester.ensureVisible(box());
    await tester.tap(box());
    await tester.pumpAndSettle();

    // The form starts at P1S, the first model by name.
    await changeModel(tester, 'X2D');

    expect(ticked(tester), isTrue);
  });

  // Without a type the box works only beside a pick, so it goes with the pick.
  testWidgets('a slot of unknown type loses its tick with the model', (
    tester,
  ) async {
    await open(tester, anyFile: true, slotType: '');
    await choose(tester, 'PLA Basic');
    await tester.tap(box());
    await tester.pumpAndSettle();
    expect(ticked(tester), isTrue);

    await changeModel(tester, 'X2D');

    expect(ticked(tester), isFalse);
  });

  testWidgets('a tick confirmed in the mapping sheet is the user\'s', (
    tester,
  ) async {
    await open(tester);
    await choose(tester, _brownOption);
    await tester.tap(find.text(pl.queueEditSpecificPrinter));
    await tester.pumpAndSettle();
    await openQueueFormPrinterSelect(tester);
    await tester.tap(
      find.descendant(
        of: byLogId('queue_edit.printer'),
        matching: find.text('Left'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(pl.queueEditMappingAuto));
    await tester.tap(find.text(pl.queueEditMappingAuto));
    await tester.pumpAndSettle();
    // Off and on again: the same value, now chosen by hand.
    await tester.tap(find.byType(Checkbox).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox).last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, pl.fmSave).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(pl.queueEditAnyModel('X2D')));
    await tester.pumpAndSettle();

    await choose(tester, 'PLA Basic (');

    expect(ticked(tester), isTrue);
  });

  QueueItem stored(Map<String, Object?> override) => QueueItem.fromJson({
    'id': 5,
    'position': 1,
    'status': 'pending',
    'archive_id': 77,
    'target_model': 'X2D',
    'sliced_for_model': 'X2D',
    'filament_overrides': [
      {'slot_id': 1, 'type': 'PLA', 'force_color_match': true, ...override},
    ],
  });

  testWidgets('an edit keeps the pick, its variant and its name', (
    tester,
  ) async {
    await open(
      tester,
      item: stored(const {
        'color': '#8B4513',
        'color_name': 'Brąz z pudełka',
        'tray_info_idx': 'GFA00',
      }),
    );
    expect(find.text(_brownOption), findsOneWidget);

    final sent = await send(tester, edit: true);

    expect(sent['tray_info_idx'], 'GFA00');
    expect(sent['color_name'], 'Brąz z pudełka');
  });

  // As the web: a stored entry is shown for what it is, so what the form says
  // and what it sends stay the same, with the inventory colours off too.
  testWidgets('a colour match alone is shown as saved with the job', (
    tester,
  ) async {
    await open(
      tester,
      offered: false,
      item: stored(const {'color': '#FF0000', 'color_name': 'Red'}),
    );

    expect(find.text('PLA (Red)'), findsOneWidget);
    final sent = await send(tester, edit: true);
    expect(sent['color'], '#FF0000');
    expect(sent['force_color_match'], isTrue);
  });

  testWidgets('a colour that is gone stays on the form as saved', (
    tester,
  ) async {
    await open(
      tester,
      item: stored(const {'color': '#123456', 'color_name': 'Granat'}),
    );

    expect(find.text('PLA (Granat)'), findsOneWidget);
    await openList(tester);
    expect(find.text(pl.queueOverrideGroupSaved.toUpperCase()), findsOneWidget);
  });

  // Two spools of one colour are two choices, and the job asks for the one
  // picked. The web sends no variant for either.
  const basic = AvailableFilament(
    type: 'PLA',
    color: '#123456',
    traySubBrands: 'PLA Basic',
    trayInfoIdx: 'GFA00',
  );
  const matte = AvailableFilament(
    type: 'PLA',
    color: '#123456',
    traySubBrands: 'PLA Matte',
    trayInfoIdx: 'GFA01',
  );
  const nameless = AvailableFilament(
    type: 'PLA',
    color: '#123456',
    trayInfoIdx: 'GFL99',
  );

  /// The field's text, the list being closed.
  Finder field(String label) => find.descendant(
    of: byLogId('queue_edit.picker').first,
    matching: find.textContaining(label),
  );

  for (final scale in testTextScales) {
    testWidgets('the picked variant is the one shown and sent, at $scale', (
      tester,
    ) async {
      await open(tester, loaded: const [basic, matte], textScale: scale);

      await choose(tester, 'PLA Matte');

      expect(field('PLA Matte'), findsOneWidget);
      expect(field('PLA Basic'), findsNothing);
      expect((await send(tester))['tray_info_idx'], 'GFA01');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a saved variant does not come back after another pick', (
    tester,
  ) async {
    await open(
      tester,
      loaded: const [basic, matte],
      item: stored(const {'color': '#123456', 'tray_info_idx': 'GFA00'}),
    );
    expect(field('PLA Basic'), findsOneWidget);

    await choose(tester, 'PLA Matte');

    expect((await send(tester, edit: true))['tray_info_idx'], 'GFA01');
  });

  testWidgets('a nameless spool asks for no variant, not even the saved one', (
    tester,
  ) async {
    await open(
      tester,
      loaded: const [basic, nameless],
      item: stored(const {'color': '#123456', 'tray_info_idx': 'GFA00'}),
    );

    await openList(tester);
    // Its label starts with the type alone; the stock rows carry a subtype first.
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is Text && (w.data?.startsWith('PLA (') ?? false),
      ),
    );
    await tester.pumpAndSettle();

    final sent = await send(tester, edit: true);
    expect(sent['color'], '#123456');
    expect(sent.containsKey('tray_info_idx'), isFalse);
  });

  testWidgets('a saved colour without a variant is neither of two variants', (
    tester,
  ) async {
    await open(
      tester,
      loaded: const [basic, matte],
      item: stored(const {'color': '#123456'}),
    );
    expect(field('PLA Basic'), findsNothing);
    expect(field('PLA Matte'), findsNothing);

    final sent = await send(tester, edit: true);
    expect(sent['color'], '#123456');
    expect(sent.containsKey('tray_info_idx'), isFalse);
  });

  testWidgets('tapping the one loaded variant pins a saved colour to it', (
    tester,
  ) async {
    await open(
      tester,
      loaded: const [basic],
      item: stored(const {'color': '#123456'}),
    );
    expect(field('PLA Basic'), findsOneWidget);

    await choose(tester, 'PLA Basic (');

    expect((await send(tester, edit: true))['tray_info_idx'], 'GFA00');
  });

  for (final scale in testTextScales) {
    testWidgets('at text x$scale no word of the form is cut: the filament '
        'list wraps and the schedule choices stack', (tester) async {
      await open(tester, textScale: scale);

      final field = tester.widget<DropdownMenu<String>>(
        find.descendant(
          of: byLogId('queue_edit.picker'),
          matching: find.byType(DropdownMenu<String>),
          matchRoot: true,
        ),
      );
      expect(field.maxLines, isNull);

      for (final label in [
        pl.queueScheduleAsap,
        pl.queueScheduleQueue,
        pl.queueScheduleSchedule,
      ]) {
        final word = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.text(label),
            matching: find.byType(RichText),
          ),
        );
        expect(word.didExceedMaxLines, isFalse, reason: label);
      }
    });
  }

  testWidgets('a nameless PLA pick is not taken for the original on Enter', (
    tester,
  ) async {
    await open(
      tester,
      offered: false,
      loaded: const [AvailableFilament(type: 'PLA', color: '#FFFFFF')],
      item: stored({'color': '#FFFFFF'}),
    );
    final menu = find.descendant(
      of: byLogId('queue_edit.picker'),
      matching: find.byType(DropdownMenu<String>),
      matchRoot: true,
    );
    await tester.tap(
      find.descendant(of: menu, matching: find.byType(IconButton)).first,
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    final body = await send(tester, edit: true);
    expect(body['color'], '#FFFFFF');
  });

  testWidgets('a picked row renamed under the same value renames the field', (
    tester,
  ) async {
    // The colour catalogue arrives after the form; until then the hue family
    // names the colour.
    final catalog = Completer<ColorCatalog>();
    await open(
      tester,
      item: stored({'color': '#FFFFFF'}),
      extra: [colorNameCatalogProvider.overrideWith((ref) => catalog.future)],
    );
    String shown() => tester
        .widget<EditableText>(
          find.descendant(
            of: byLogId('queue_edit.picker'),
            matching: find.byType(EditableText),
          ),
        )
        .controller
        .text;
    expect(shown(), startsWith('PLA Basic ('));
    expect(shown(), isNot(contains('Jade White')));

    catalog.complete(const ColorCatalog(byHex: {'ffffff': 'Jade White'}));
    await tester.pumpAndSettle();

    expect(shown(), 'PLA Basic (Jade White)');
  });

  // The file is Basic in this colour and the job had picked Matte of it.
  for (final (own, saved, sent) in [
    ('GFA00', 'GFA01', null),
    ('GFA00', 'GFA00', 'GFA00'),
    (null, 'GFA01', null),
  ]) {
    testWidgets('back to the original of $own, saved $saved sends $sent', (
      tester,
    ) async {
      await open(
        tester,
        slotColor: '#123456',
        slotVariant: own,
        loaded: const [basic, matte],
        item: stored({'color': '#123456', 'tray_info_idx': saved}),
      );

      await openList(tester);
      // The list opens at the picked row, so the first one is scrolled away.
      final original = find.textContaining(pl.queueEditOriginal).last;
      await tester.ensureVisible(original);
      await tester.pumpAndSettle();
      await tester.tap(original);
      await tester.pumpAndSettle();

      final body = await send(tester, edit: true);
      expect(body['tray_info_idx'], sent);
      expect(body['force_color_match'], isTrue);
    });
  }

  testWidgets('tapping a nameless row drops the variant saved for it', (
    tester,
  ) async {
    await open(
      tester,
      loaded: const [nameless],
      item: stored(const {'color': '#123456', 'tray_info_idx': 'GFL99'}),
    );

    await openList(tester);
    await tester.tap(
      find
          .byWidgetPredicate(
            (w) => w is Text && (w.data?.startsWith('PLA (') ?? false),
          )
          .last,
    );
    await tester.pumpAndSettle();

    final body = await send(tester, edit: true);
    expect(body.containsKey('tray_info_idx'), isFalse);
  });

  testWidgets(
    'tapping the shelf row shown pins a saved colour to its variant',
    (tester) async {
      await open(tester, item: stored(const {'color': '#8B4513'}));
      expect(field(_brownOption), findsOneWidget);

      await choose(tester, _brownOption);

      expect((await send(tester, edit: true))['tray_info_idx'], 'GFA00');
    },
  );

  testWidgets('a re-tap of the shelf row shown leaves the box unticked', (
    tester,
  ) async {
    await open(tester);
    await choose(tester, _brownOption);
    await tester.tap(box());
    await tester.pumpAndSettle();

    await choose(tester, _brownOption);

    expect(ticked(tester), isFalse);
  });

  const onRight = AvailableFilament(
    type: 'PLA',
    color: '#00AA00',
    traySubBrands: 'PLA Tough',
    trayInfoIdx: 'GFA09',
    extruderId: 0,
  );
  const onLeft = AvailableFilament(
    type: 'PLA',
    color: '#0000AA',
    traySubBrands: 'PLA Silk',
    trayInfoIdx: 'GFA05',
    extruderId: 1,
  );

  for (final (nozzle, shown, hidden) in [
    (0, 'PLA Tough', 'PLA Silk'),
    (1, 'PLA Silk', 'PLA Tough'),
  ]) {
    testWidgets('the list of a slot on nozzle $nozzle offers $shown only', (
      tester,
    ) async {
      await open(tester, slotNozzle: nozzle, loaded: const [onRight, onLeft]);

      await openList(tester);

      expect(find.textContaining(shown), findsOneWidget);
      expect(find.textContaining(hidden), findsNothing);
    });
  }

  testWidgets('a saved pick from the other nozzle is kept as saved', (
    tester,
  ) async {
    await open(
      tester,
      slotNozzle: 0,
      loaded: const [onRight, onLeft],
      item: stored(const {'color': '#0000AA', 'tray_info_idx': 'GFA05'}),
    );
    expect(field('PLA Silk'), findsNothing);

    final sent = await send(tester, edit: true);

    expect(sent['color'], '#0000AA');
    expect(sent['tray_info_idx'], 'GFA05');
  });

  // A list built from the job's strings would change once the file is read.
  for (final scale in testTextScales) {
    testWidgets('a spinner stands in until the file is read, at $scale', (
      tester,
    ) async {
      final file = Completer<void>();
      await open(
        tester,
        file: file,
        textScale: scale,
        item: stored(const {'slot_id': 2, 'color': '#FFFFFF'}),
      );
      expect(find.byType(DashLoading), findsOneWidget);
      expect(byLogId('queue_edit.picker'), findsNothing);
      expect(tester.takeException(), isNull);

      file.complete();
      await tester.pumpAndSettle();

      expect(find.byType(DashLoading), findsNothing);
      expect(byLogId('queue_edit.picker'), findsOneWidget);
    });
  }

  testWidgets('a file that cannot be read does not spin for ever', (
    tester,
  ) async {
    final file = Completer<void>();
    await open(
      tester,
      file: file,
      fileFails: true,
      item: stored(const {'color': '#FFFFFF'}),
    );

    file.complete();
    await tester.pumpAndSettle();

    expect(find.byType(DashLoading), findsNothing);
  });

  testWidgets('saving while the file is read waits for its slots', (
    tester,
  ) async {
    final file = Completer<void>();
    await open(
      tester,
      file: file,
      item: stored(const {'slot_id': 2, 'color': '#FFFFFF'}),
    );

    await tester.tap(find.widgetWithText(FilledButton, pl.queueEditSave));
    await tester.pump();
    expect(sentRequests, isEmpty);

    file.complete();
    await tester.pumpAndSettle();

    final sent = (capturedBody!['filament_overrides'] as List<dynamic>).single;
    expect((sent as Map<String, dynamic>)['slot_id'], 2);
  });

  // For one printer the override list is not on screen, so nothing but the save
  // itself keeps the file's parse alive.
  for (final late in [true, false]) {
    testWidgets('a save for one printer keeps the file\'s slots, late: $late', (
      tester,
    ) async {
      final file = Completer<void>();
      if (!late) file.complete();
      await open(
        tester,
        file: file,
        item: QueueItem.fromJson({
          'id': 5,
          'position': 1,
          'status': 'pending',
          'archive_id': 77,
          'printer_id': 1,
          'filament_overrides': [
            {'slot_id': 2, 'type': 'PLA', 'color': '#FFFFFF'},
          ],
        }),
      );

      printers.statusDelay = const Duration(milliseconds: 500);
      await tester.tap(find.widgetWithText(FilledButton, pl.queueEditSave));
      await tester.pump();
      if (late) file.complete();
      // Frames pass while the printer answers.
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();

      final sent = capturedBody!['filament_overrides'] as List<dynamic>?;
      expect((sent?.single as Map<String, dynamic>?)?['slot_id'], 2);
    });
  }

  // Rows shown first and the shelf added after would be a list that changes.
  testWidgets('the spinner waits for the server to say if the shelf is on', (
    tester,
  ) async {
    final flags = Completer<void>();
    await open(tester, flags: flags, item: stored(const {'color': '#FFFFFF'}));
    expect(find.byType(DashLoading), findsOneWidget);

    flags.complete();
    await tester.pumpAndSettle();

    expect(find.byType(DashLoading), findsNothing);
  });

  testWidgets('two taps on save before the screen redraws send once', (
    tester,
  ) async {
    await open(tester, item: stored(const {'color': '#FFFFFF'}));
    final save = find.widgetWithText(FilledButton, pl.queueEditSave);

    await tester.tap(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(sentRequests.where((r) => r.method == 'PATCH'), hasLength(1));
  });

  // The job's summary names no slot 2, so the guessed rows miss it.
  testWidgets('a file that cannot be read keeps the stored override', (
    tester,
  ) async {
    final file = Completer<void>()..complete();
    await open(
      tester,
      file: file,
      fileFails: true,
      item: stored(const {
        'slot_id': 2,
        'color': '#FFFFFF',
        'tray_info_idx': 'GFA00',
      }),
    );
    await tester.pumpAndSettle();

    final sent = await send(tester, edit: true);

    expect(sent['slot_id'], 2);
    expect(sent['color'], '#FFFFFF');
    expect(sent['tray_info_idx'], 'GFA00');
    expect(sent['force_color_match'], isTrue);
  });

  // A stored tick on a slot whose type nobody knows sends nothing and shows
  // unticked; picking a filament must not reveal it.
  testWidgets('a tick that was not shown does not appear with a pick', (
    tester,
  ) async {
    await open(
      tester,
      item: QueueItem.fromJson({
        'id': 5,
        'position': 1,
        'status': 'pending',
        'target_model': 'X2D',
        'filament_color': '#FF0000',
        'filament_overrides': [
          {'slot_id': 1, 'force_color_match': true},
        ],
      }),
    );
    expect(ticked(tester), isFalse);

    await choose(tester, 'PLA Basic');

    expect(ticked(tester), isFalse);
    expect((await send(tester, edit: true))['force_color_match'], isFalse);
  });
}
