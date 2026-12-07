import 'package:bambuddy_mobile/core/models/available_filament.dart';
import 'package:bambuddy_mobile/core/models/filament_requirement.dart';
import 'package:bambuddy_mobile/core/models/inventory_filament.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/orders/orders_providers.dart';
import 'package:bambuddy_mobile/features/queue/queue_edit_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

  @override
  Future<List<InventoryFilament>> fetchInventoryFilaments() async {
    asked++;
    return const [_brown, _green];
  }

  @override
  Future<List<Printer>> fetchPrinters() async => const [];

  @override
  Future<PrinterStatus?> fetchStatus(int printerId) async => null;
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
  }) async {
    usePhoneWindow(tester, dp: 3200);
    await tester.pumpWidget(
      queueFormScreen(
        item ?? archiveDraft(printerId: null),
        schedule: QueueScheduleType.queue,
        mode: item == null ? QueueEditMode.create : QueueEditMode.edit,
        requirements: const [
          FilamentRequirement(
            slotId: 1,
            type: 'PLA',
            color: '#FF0000',
            usedGrams: 100,
          ),
        ],
        availableFilaments: const [
          AvailableFilament(
            type: 'PLA',
            color: '#FFFFFF',
            traySubBrands: 'PLA Basic',
          ),
        ],
        extra: [
          serverUiFlagsProvider.overrideWith(
            (ref) async => {'filament_override_inventory': offered},
          ),
          printersRepositoryProvider.overrideWithValue(printers),
          // The server that has a copies stepper.
          batchListingProvider.overrideWithValue(const AsyncData(true)),
          batchOrdersProvider.overrideWithValue(const AsyncData(false)),
        ],
        textScale: textScale,
      ),
    );
    await tester.pumpAndSettle();
    // "Any X2D": the override belongs to a job for any printer of the model.
    if (item == null) {
      await tester.tap(find.text(pl.queueEditAnyModel('X2D')));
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

  for (final scale in [1.0, 2.0]) {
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
}
