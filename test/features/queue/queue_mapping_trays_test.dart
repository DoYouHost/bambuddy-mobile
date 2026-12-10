import 'package:bambuddy_mobile/core/ams/filament_scope.dart';
import 'package:bambuddy_mobile/core/models/archive.dart';
import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/models/filament_requirement.dart';
import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/data/printer_commands_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_providers.dart';
import 'package:bambuddy_mobile/features/queue/queue_mapping_sheet.dart';
import 'package:bambuddy_mobile/features/slicer/slice_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

/// The mapping sheet as the web's print dialog maps
/// (`useFilamentMapping.ts`, ported in `filament_mapping.dart` and checked
/// case by case in `filament_mapping_test.dart`): what it starts from, what it
/// sends, and what it shows about each slot.
class _Printers extends PrintersRepository {
  _Printers(this._status) : super(Dio());

  final PrinterStatus? _status;
  int fetches = 0;

  @override
  Future<PrinterStatus?> fetchStatus(int printerId) async {
    fetches++;
    return _status;
  }

  @override
  Future<SlotInventory> fetchInventoryRemain(int printerId) async =>
      (grams: const <int, double>{}, spools: const <int, SlotSpool>{});
}

/// Counts the re-reads the sheet asks for.
class _Commands extends PrinterCommandsRepository {
  _Commands() : super(Dio());

  int refreshes = 0;

  @override
  Future<void> refreshStatus(int printerId) async => refreshes++;
}

class _Shelf extends InventoryNotifier {
  @override
  Future<InventoryState> build() async {
    // Arrives after the slots, as a shelf nobody had open does.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    return InventoryState(
      spools: [
        const Spool(id: 1, material: 'PLA', labelWeight: 1000, weightUsed: 898),
      ],
      assignments: [
        const SpoolAssignment(spoolId: 1, printerId: 1, amsId: 0, trayId: 0),
      ],
    );
  }
}

const _twoReds = PrinterStatus(
  id: 1,
  ams: [
    AmsUnit(
      id: 0,
      trays: [
        AmsTray(id: 0, trayType: 'PLA', trayColor: 'FF0000FF', remain: 100),
        AmsTray(id: 1, trayType: 'PLA', trayColor: 'FF0000FF', remain: 66),
      ],
    ),
  ],
);

const _redPla = FilamentRequirement(slotId: 1, type: 'PLA', color: '#FF0000');

void main() {
  late _Printers printers;
  late _Commands commands;
  List<int>? answer;

  Future<void> open(
    WidgetTester tester, {
    PrinterStatus? status = _twoReds,
    List<FilamentRequirement> requirements = const [_redPla],
    List<int>? stored,
    List<int>? startFrom,
    ({int printerId, List<int> mapping})? slicer,
    List<FilamentPolicy>? policies,
  }) async {
    printers = _Printers(status);
    commands = _Commands();
    answer = null;
    await tester.pumpWidget(
      ProviderScope(
        // A second open starts over: a kept notifier would keep the first user.
        key: UniqueKey(),
        retry: neverRetry,
        overrides: [
          fakeServerProfileOverride(),
          printersRepositoryProvider.overrideWithValue(printers),
          inventoryBackendOverride(),
          inventoryProvider.overrideWith(_Shelf.new),
          serverSettingsOverride(const {}),
          currentUserOverride(
            CurrentUser(
              id: 5,
              username: 'u',
              isAdmin: false,
              filamentPolicies: policies,
            ),
          ),
          printRequirementsProvider.overrideWith(
            (ref, key) async => requirements,
          ),
          printerCommandsRepositoryProvider.overrideWithValue(commands),
          mappingArchiveProvider.overrideWith(
            (ref, id) async => Archive(
              id: id,
              filename: 'cube.3mf',
              status: 'completed',
              slicerAmsMapping: slicer,
            ),
          ),
        ],
        child: plApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => answer = await showQueueMappingSheet(
                context,
                item: QueueItem(
                  id: 1,
                  position: 1,
                  status: 'pending',
                  archiveId: 5,
                  amsMapping: stored,
                ),
                printerId: 1,
                confirmLabel: 'OK',
                startFrom: startFrom,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> confirm(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(FilledButton, 'OK'));
    await tester.pumpAndSettle();
  }

  testWidgets('it sends the whole mapping it shows, as the web', (
    tester,
  ) async {
    // Two red PLA spools: the first exact match wins.
    await open(tester);
    await confirm(tester);
    expect(answer, [0]);
  });

  testWidgets('a spool the user may not print with is not matched', (
    tester,
  ) async {
    // The first red tray carries the one blocked preset (#3522).
    const status = PrinterStatus(
      id: 1,
      ams: [
        AmsUnit(
          id: 0,
          trays: [
            AmsTray(
              id: 0,
              trayType: 'PLA',
              trayColor: 'FF0000FF',
              trayInfoIdx: 'GFA01',
            ),
            AmsTray(id: 1, trayType: 'PLA', trayColor: 'FF0000FF'),
          ],
        ),
      ],
    );
    await open(tester, status: status);
    await confirm(tester);
    expect(answer, [0]);

    await open(
      tester,
      status: status,
      policies: const [
        FilamentPolicy(
          mode: 'block',
          rules: [FilamentRule('filament_id', 'GFA01')],
        ),
      ],
    );
    await confirm(tester);
    expect(answer, [1]);
  });

  const noRedTray = [
    FilamentPolicy(
      mode: 'block',
      rules: [FilamentRule('filament_id', 'GFA01')],
    ),
  ];
  const oneBlocked = PrinterStatus(
    id: 1,
    ams: [
      AmsUnit(
        id: 0,
        trays: [
          AmsTray(
            id: 0,
            trayType: 'PLA',
            trayColor: 'FF0000FF',
            trayInfoIdx: 'GFA01',
          ),
          AmsTray(id: 1, trayType: 'PLA', trayColor: 'FF0000FF'),
        ],
      ),
    ],
  );
  final reason = pl.filamentBlockedSlot('PLA (GFA01)');

  testWidgets('the picker lists a blocked slot with the reason and will not '
      'take it', (tester) async {
    await open(tester, status: oneBlocked, policies: noRedTray);
    await tester.tap(find.text('PLA').first);
    await tester.pumpAndSettle();

    expect(find.text(reason), findsOneWidget);
    await tester.tap(find.text(reason));
    await tester.pumpAndSettle();
    // Still open: nothing was picked.
    expect(byLogId('queue_mapping.tray_auto'), findsOneWidget);
  });

  testWidgets('with only blocked slots the row says why, not that nothing is '
      'loaded', (tester) async {
    await open(
      tester,
      status: oneBlocked,
      policies: const [
        FilamentPolicy(mode: 'block', rules: [FilamentRule('material', 'PLA')]),
      ],
    );

    expect(find.text(pl.mappingTypeNotLoaded), findsNothing);
    expect(find.text(reason), findsOneWidget);
    expect(find.text(pl.mappingStatusBlocked), findsOneWidget);
    expect(find.text(pl.filamentBlockedFile('PLA')), findsOneWidget);
  });

  testWidgets('a type whose only spool is blocked reads blocked, not missing', (
    tester,
  ) async {
    // The file names no preset, so nothing of its own is refused.
    await open(
      tester,
      status: const PrinterStatus(
        id: 1,
        ams: [
          AmsUnit(
            id: 0,
            trays: [
              AmsTray(
                id: 0,
                trayType: 'PLA',
                trayColor: 'FF0000FF',
                trayInfoIdx: 'GFA01',
              ),
            ],
          ),
        ],
      ),
      policies: noRedTray,
    );

    expect(find.text(pl.mappingStatusBlocked), findsOneWidget);
    expect(find.text(pl.mappingStatusTypeNotFound), findsNothing);
    expect(find.text(reason), findsOneWidget);
  });

  testWidgets('a blocked spool on the other nozzle is not the reason', (
    tester,
  ) async {
    await open(
      tester,
      status: const PrinterStatus(
        id: 1,
        amsExtruderMap: {0: 1},
        ams: [
          AmsUnit(
            id: 0,
            trays: [
              AmsTray(
                id: 0,
                trayType: 'PLA',
                trayColor: 'FF0000FF',
                trayInfoIdx: 'GFA01',
              ),
            ],
          ),
        ],
      ),
      requirements: const [
        FilamentRequirement(
          slotId: 1,
          type: 'PLA',
          color: '#FF0000',
          nozzleId: 0,
        ),
      ],
      policies: noRedTray,
    );

    expect(find.text(reason), findsNothing);
    expect(find.text(pl.mappingTypeNotLoaded), findsOneWidget);
    expect(find.text(pl.mappingStatusTypeNotFound), findsOneWidget);
  });

  testWidgets('a stored mapping is where it starts', (tester) async {
    // The web seeds its manual picks from the queue item's mapping.
    await open(tester, stored: [1]);
    await confirm(tester);
    expect(answer, [1]);
  });

  testWidgets('the caller\'s newer mapping outranks the stored one', (
    tester,
  ) async {
    // The edit form after a pick, and after a printer switch emptied it.
    await open(tester, startFrom: [1]);
    await confirm(tester);
    expect(answer, [1]);

    await open(tester, stored: [1], startFrom: const []);
    await confirm(tester);
    expect(answer, [0]);
  });

  testWidgets('dropping a pick lets the match decide again', (tester) async {
    await open(tester, stored: [1]);
    await tester.tap(find.text('PLA').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(pl.mappingPickTray).last);
    await tester.pumpAndSettle();
    await confirm(tester);
    expect(answer, [0]);
  });

  testWidgets('the mapping keeps the file\'s slot numbers', (tester) async {
    // A plate printing only slot 3 sends [-1, -1, tray] (`buildAmsMapping`).
    await open(
      tester,
      requirements: const [
        FilamentRequirement(slotId: 3, type: 'PLA', color: '#FF0000'),
      ],
    );
    await confirm(tester);
    expect(answer, [-1, -1, 0]);
  });

  testWidgets('a printer reporting no loaded slot sends no mapping', (
    tester,
  ) async {
    // Nothing from the inventory either, though the shelf assigns a spool
    // to the first slot: the web reads the live status alone.
    const unloaded = PrinterStatus(
      id: 1,
      ams: [
        AmsUnit(id: 0, trays: [AmsTray(id: 0)]),
      ],
    );
    await open(tester, status: unloaded, stored: [1]);
    expect(find.textContaining('Brak filamentów'), findsOneWidget);
    await confirm(tester);
    expect(answer, isEmpty);
  });

  testWidgets('a slot with a spool shows its grams, the rest only the type', (
    tester,
  ) async {
    // The web's picker: grams left on the built-in inventory's spool and no
    // percent (`FilamentMapping.tsx`, trayRemainingWeightMap).
    await open(
      tester,
      status: const PrinterStatus(
        id: 1,
        ams: [
          AmsUnit(
            id: 0,
            trays: [
              AmsTray(id: 0, trayType: 'PLA', remain: 100),
              AmsTray(id: 1, trayType: 'PETG', remain: 66),
            ],
          ),
        ],
      ),
    );
    await tester.tap(find.text('PLA').first);
    await tester.pumpAndSettle();

    // Slot 1 has a spool on the shelf, slot 2 none.
    expect(find.text(pl.inventoryRemaining('102')), findsOneWidget);
    expect(find.textContaining('A2: PETG'), findsOneWidget);
    // The shelf arriving late re-reads nothing: the status was fetched once.
    expect(printers.fetches, 1);
  });

  testWidgets('two external holders are Ext-L and Ext-R, as the web', (
    tester,
  ) async {
    // `useFilamentMapping.ts`: the letters on the machine, untranslated.
    await open(
      tester,
      status: const PrinterStatus(
        id: 1,
        vtTray: [
          AmsTray(id: 254, trayType: 'TPU'),
          AmsTray(id: 255, trayType: 'PLA'),
        ],
      ),
    );
    await tester.tap(find.text('PLA').first);
    await tester.pumpAndSettle();

    expect(find.textContaining('Ext-L: TPU'), findsOneWidget);
    expect(find.textContaining('Ext-R: PLA'), findsWidgets);
  });

  group('the slicer\'s mapping', () {
    testWidgets('is offered for the printer it was made for', (tester) async {
      await open(tester, slicer: (printerId: 1, mapping: [1]));
      expect(find.text(pl.mappingUseSlicer), findsOneWidget);

      await tester.tap(find.text(pl.mappingUseSlicer));
      await tester.pumpAndSettle();
      await confirm(tester);
      expect(answer, [1]);
    });

    testWidgets('turned off, gives the match back', (tester) async {
      await open(tester, slicer: (printerId: 1, mapping: [1]));
      await tester.tap(find.text(pl.mappingUseSlicer));
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.mappingUseSlicer));
      await tester.pumpAndSettle();
      await confirm(tester);
      expect(answer, [0]);
    });

    testWidgets('is not offered to another printer', (tester) async {
      await open(tester, slicer: (printerId: 2, mapping: [1]));
      expect(find.text(pl.mappingUseSlicer), findsNothing);
    });
  });

  testWidgets('re-read asks the printer and reads the status again', (
    tester,
  ) async {
    await open(tester);
    expect(printers.fetches, 1);

    await tester.tap(find.text(pl.mappingReRead));
    await tester.pumpAndSettle();

    expect(commands.refreshes, 1);
    expect(printers.fetches, 2);
  });
}
