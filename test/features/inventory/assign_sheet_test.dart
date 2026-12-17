import 'package:bambuddy_mobile/core/models/external_slot.dart';
import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/external_slot_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/providers.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_providers.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

/// The shelf, recording what the assign sheet saves.
class _Shelf extends FixedInventory {
  _Shelf()
    : super(
        InventoryState(
          spools: [Spool(id: 7, material: 'PETG', brand: 'Loose')],
        ),
      );

  final drafts = <SpoolAssignmentDraft>[];

  SlotConfigOutcome outcome = SlotConfigOutcome.configured;

  @override
  Future<SlotConfigOutcome> assignSpool(
    SpoolAssignmentDraft draft, {
    SpoolAssignment? from,
  }) async {
    drafts.add(draft);
    return outcome;
  }
}

class _Statuses extends PrinterStatusesNotifier {
  @override
  Map<int, PrinterStatus> build() => {
    // An H3C whose first frame lists no unit and names no model.
    4: const PrinterStatus(id: 4, connected: true),
    // A P3C with its AMS 3P unplugged: an AMS-HT and the rack inputs, and no
    // model on the frame.
    6: const PrinterStatus(
      id: 6,
      connected: true,
      vtTray: [AmsTray(id: 249)],
      ams: [
        AmsUnit(id: 128, trays: [AmsTray(id: 0)]),
      ],
    ),
    // A dual-nozzle machine with a feeder and a dryer on its two holders.
    7: const PrinterStatus(
      id: 7,
      connected: true,
      vtTray: [AmsTray(id: 254), AmsTray(id: 255)],
    ),
    for (final (id, unit) in [(1, 32), (2, 0)])
      id: PrinterStatus(
        id: id,
        connected: true,
        // Input 251 feeds hotend 4: Ext-5, stored as tray 6.
        vtTray: [if (unit == 32) const AmsTray(id: 251, trayType: 'PETG')],
        ams: [
          AmsUnit(
            id: unit,
            trays: [
              for (var t = 0; t < (unit == 32 ? 9 : 4); t++) AmsTray(id: t),
            ],
          ),
        ],
      ),
  };
}

void main() {
  late _Shelf shelf;

  Future<void> openAssign(
    WidgetTester tester, {
    double scale = 1.0,
    bool twin = false,
  }) async {
    shelf = _Shelf();
    usePhoneWindow(tester, dp: 2400);
    await pumpPhone(
      tester,
      const InventoryScreen(),
      builder: textScaled(scale),
      overrides: [
        inventoryProvider.overrideWith(() => shelf),
        noServerProfileOverride,
        printerStatusesProvider.overrideWith(_Statuses.new),
        externalSlotsProvider.overrideWith(
          (ref, printerId) async => printerId == 7
              ? const ExternalSlotSettings({
                  254: ExternalSlotSetting(name: 'Feeder'),
                  255: ExternalSlotSetting(name: 'Dryer'),
                })
              : const ExternalSlotSettings(),
        ),
        fixedDashboardOverride(
          DashboardState(
            printers: [
              PrinterWithStatus(
                printer: Printer(id: 1, name: 'Rack', model: 'H3C'),
              ),
              PrinterWithStatus(
                printer: Printer(id: 2, name: 'Carbon', model: 'X1C'),
              ),
              // Not in the live statuses: an H3C known only by its model.
              PrinterWithStatus(
                printer: Printer(id: 3, name: 'Asleep', model: 'H3C'),
              ),
              PrinterWithStatus(
                printer: Printer(id: 4, name: 'Waking', model: 'H3C'),
              ),
              PrinterWithStatus(
                printer: Printer(id: 5, name: 'Seven', model: 'P3C'),
              ),
              PrinterWithStatus(
                printer: Printer(id: 6, name: 'Unplugged', model: 'P3C'),
              ),
              if (twin)
                PrinterWithStatus(
                  printer: Printer(
                    id: 7,
                    name: 'Twin',
                    model: 'H2D',
                    nozzleCount: 2,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    await settle(tester);
    await tester.tap(find.text('Loose PETG').first);
    await settle(tester);
    await tester.tap(byLogId('spool_actions.assign'));
    await settle(tester);
  }

  Future<void> pick(WidgetTester tester, String menu, String option) async {
    await tester.tap(byLogId(menu));
    await settle(tester);
    await tester.ensureVisible(byLogId(option).last);
    await settle(tester);
    await tester.tap(byLogId(option).last);
    await settle(tester);
  }

  Future<void> choosePrinter(WidgetTester tester, String name) async {
    await tester.tap(byLogId('spool_assign.printer'));
    await settle(tester);
    await tester.ensureVisible(find.text(name).last);
    await settle(tester);
    await tester.tap(find.text(name).last);
    await settle(tester);
  }

  for (final (outcome, said) in [
    (SlotConfigOutcome.configured, pl.inventorySpoolAssigned),
    (SlotConfigOutcome.waitsForSpool, pl.inventorySpoolAssignedWaitsSpool),
    (SlotConfigOutcome.waitsForPrinter, pl.inventorySpoolAssignedWaitsPrinter),
  ]) {
    testWidgets('saving says what happened to the slot: ${outcome.name}', (
      tester,
    ) async {
      await openAssign(tester);
      shelf.outcome = outcome;

      await tester.tap(byLogId('spool_assign.save'));
      await settle(tester);

      expect(find.text(said), findsOneWidget);
    });
  }

  testWidgets('an AMS 3H offers all nine slots', (tester) async {
    await openAssign(tester);
    await tester.tap(byLogId('spool_assign.slot'));
    await settle(tester);
    expect(byLogId('spool_assign.slot.8'), findsWidgets);
    expect(byLogId('spool_assign.slot.9'), findsNothing);
    await tester.ensureVisible(byLogId('spool_assign.slot.8').last);
    await settle(tester);
    await tester.tap(byLogId('spool_assign.slot.8').last);
    await settle(tester);

    await tester.tap(byLogId('spool_assign.save'));
    await settle(tester);
    final draft = shelf.drafts.single;
    expect((draft.printerId, draft.amsId, draft.trayId), (1, 32, 8));
  });

  testWidgets('a printer with a four-slot AMS takes slot 9 back to 1', (
    tester,
  ) async {
    await openAssign(tester);
    await pick(tester, 'spool_assign.slot', 'spool_assign.slot.8');
    await choosePrinter(tester, 'Carbon');
    expect(byLogId('spool_assign.slot.8'), findsNothing);

    await tester.tap(byLogId('spool_assign.save'));
    await settle(tester);
    final draft = shelf.drafts.single;
    expect((draft.amsId, draft.trayId), (0, 0));
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets("the H3C's input menu fits at text scale $scale", (
      tester,
    ) async {
      await openAssign(tester, scale: scale);
      await tester.tap(find.text(pl.externalSpool));
      await settle(tester);
      await tester.tap(byLogId('spool_assign.input'));
      await settle(tester);
      // An overflow is a FlutterError, which fails the test on its own.
      expect(find.text('Ext-5 · PETG'), findsWidgets);
    });
  }

  testWidgets("an H3C's external spool goes to the input picked, Ext-n", (
    tester,
  ) async {
    await openAssign(tester);
    await tester.tap(find.text(pl.externalSpool));
    await settle(tester);
    expect(find.text(pl.inventoryAssignExternalHint), findsNothing);
    await tester.tap(byLogId('spool_assign.input'));
    await settle(tester);
    expect(find.text('Ext-5 · PETG'), findsWidgets);
    expect(find.text('Ext-1 · ${pl.traySlotEmpty}'), findsWidgets);
    await tester.ensureVisible(byLogId('spool_assign.input.6').last);
    await settle(tester);
    await tester.tap(byLogId('spool_assign.input.6').last);
    await settle(tester);

    await tester.tap(byLogId('spool_assign.save'));
    await settle(tester);
    final draft = shelf.drafts.single;
    expect((draft.printerId, draft.amsId, draft.trayId), (1, 255, 6));
  });

  testWidgets('a dual-nozzle machine offers its two holders by their names', (
    tester,
  ) async {
    await openAssign(tester, twin: true);
    await choosePrinter(tester, 'Twin');
    await tester.tap(find.text(pl.externalSpool));
    await settle(tester);

    expect(
      find.descendant(
        of: byLogId('spool_assign.extruder'),
        matching: find.text('Feeder'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: byLogId('spool_assign.extruder'),
        matching: find.text('Dryer'),
      ),
      findsOneWidget,
    );
    expect(find.text(pl.extruderLeft), findsNothing);
  });

  testWidgets('a printer with one holder takes a rack input back to it', (
    tester,
  ) async {
    await openAssign(tester);
    await tester.tap(find.text(pl.externalSpool));
    await settle(tester);
    await pick(tester, 'spool_assign.input', 'spool_assign.input.6');
    await choosePrinter(tester, 'Carbon');
    expect(byLogId('spool_assign.input'), findsNothing);

    await tester.tap(byLogId('spool_assign.save'));
    await settle(tester);
    final draft = shelf.drafts.single;
    expect((draft.printerId, draft.amsId, draft.trayId), (2, 255, 0));
  });

  testWidgets('an H3C input defaults to Ext-1', (tester) async {
    await openAssign(tester);
    await tester.tap(find.text(pl.externalSpool));
    await settle(tester);
    expect(find.text('Ext-1 · ${pl.traySlotEmpty}'), findsWidgets);

    await tester.tap(byLogId('spool_assign.save'));
    await settle(tester);
    final draft = shelf.drafts.single;
    expect((draft.printerId, draft.amsId, draft.trayId), (1, 255, 1));
  });

  testWidgets('Ext-1 does not follow the spool to a one-holder printer', (
    tester,
  ) async {
    // Ext-1 is tray 1, which a printer with one holder does not have.
    await openAssign(tester);
    await tester.tap(find.text(pl.externalSpool));
    await settle(tester);
    await choosePrinter(tester, 'Carbon');

    await tester.tap(byLogId('spool_assign.save'));
    await settle(tester);
    final draft = shelf.drafts.single;
    expect((draft.printerId, draft.amsId, draft.trayId), (2, 255, 0));
  });

  testWidgets('an H3C with no status yet offers its AMS 3H and nine slots', (
    tester,
  ) async {
    await openAssign(tester);
    await choosePrinter(tester, 'Asleep');

    expect(find.text('AMS 3H'), findsWidgets);
    await pick(tester, 'spool_assign.slot', 'spool_assign.slot.8');
    await tester.tap(byLogId('spool_assign.save'));
    await settle(tester);
    final draft = shelf.drafts.single;
    expect((draft.printerId, draft.amsId, draft.trayId), (3, 32, 8));
  });

  testWidgets('back on the H3C after another printer the input is Ext-1', (
    tester,
  ) async {
    await openAssign(tester);
    await tester.tap(find.text(pl.externalSpool));
    await settle(tester);
    await pick(tester, 'spool_assign.input', 'spool_assign.input.6');
    await choosePrinter(tester, 'Carbon');
    await choosePrinter(tester, 'Rack');

    await tester.tap(byLogId('spool_assign.save'));
    await settle(tester);
    final draft = shelf.drafts.single;
    expect((draft.printerId, draft.amsId, draft.trayId), (1, 255, 1));
  });

  testWidgets("an H3C's model counts when its status says nothing yet", (
    tester,
  ) async {
    await openAssign(tester);
    await choosePrinter(tester, 'Waking');
    expect(find.text('AMS 3H'), findsWidgets);
    await tester.tap(find.text(pl.externalSpool));
    await settle(tester);
    expect(byLogId('spool_assign.input'), findsOneWidget);
  });

  testWidgets('a P3C offers its AMS 3P with seven slots', (tester) async {
    await openAssign(tester);
    await choosePrinter(tester, 'Seven');
    expect(find.text('AMS 3P'), findsWidgets);
    await tester.tap(byLogId('spool_assign.slot'));
    await settle(tester);
    expect(byLogId('spool_assign.slot.6'), findsWidgets);
    expect(byLogId('spool_assign.slot.7'), findsNothing);
    await tester.ensureVisible(byLogId('spool_assign.slot.6').last);
    await settle(tester);
    await tester.tap(byLogId('spool_assign.slot.6').last);
    await settle(tester);

    await tester.tap(byLogId('spool_assign.save'));
    await settle(tester);
    final draft = shelf.drafts.single;
    expect((draft.printerId, draft.amsId, draft.trayId), (5, 33, 6));
  });

  testWidgets('a P3C without its AMS 3P listed still has seven inputs', (
    tester,
  ) async {
    await openAssign(tester);
    await choosePrinter(tester, 'Unplugged');
    await tester.tap(find.text(pl.externalSpool));
    await settle(tester);
    await tester.tap(byLogId('spool_assign.input'));
    await settle(tester);
    expect(find.text('Ext-7 · ${pl.traySlotEmpty}'), findsWidgets);
    expect(find.text('Ext-8 · ${pl.traySlotEmpty}'), findsNothing);
  });

  testWidgets('a P3C has seven inputs, and Ext-9 does not follow to it', (
    tester,
  ) async {
    await openAssign(tester);
    await tester.tap(find.text(pl.externalSpool));
    await settle(tester);
    // Input 247, the H3C's Ext-9, is tray 2.
    await pick(tester, 'spool_assign.input', 'spool_assign.input.2');
    await choosePrinter(tester, 'Seven');
    await tester.tap(byLogId('spool_assign.input'));
    await settle(tester);
    expect(find.text('Ext-7 · ${pl.traySlotEmpty}'), findsWidgets);
    expect(find.text('Ext-8 · ${pl.traySlotEmpty}'), findsNothing);
    await tester.tap(find.text('Ext-1 · ${pl.traySlotEmpty}').last);
    await settle(tester);

    await tester.tap(byLogId('spool_assign.save'));
    await settle(tester);
    final draft = shelf.drafts.single;
    expect((draft.printerId, draft.amsId, draft.trayId), (5, 255, 1));
  });
}
