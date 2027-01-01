import 'package:bambuddy_mobile/core/ams/color_names.dart';
import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/core/models/inventory_bulk.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/features/common/color_catalog.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_providers.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_screen.dart';
import 'package:bambuddy_mobile/features/inventory/stock_by_colour_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

/// Issue #96: identical new spools as one row, from the user's side - turning
/// it on, opening a group, picking it for a bulk action - and the stock of each
/// colour on a screen of its own.
class _Shelf extends InventoryNotifier {
  _Shelf(this._state);

  final InventoryState _state;
  final List<Set<int>> archived = [];
  int refreshes = 0;

  void put(InventoryState next) => state = AsyncData(next);

  @override
  Future<InventoryState> build() async => _state;

  @override
  Future<void> refresh({bool askBackend = false}) async => refreshes++;

  @override
  Future<BulkOutcome> archiveSpools(Iterable<int> ids) async {
    archived.add(ids.toSet());
    return BulkOutcome(ok: ids.length);
  }
}

Spool _black(int id, {double used = 0, String? location}) => Spool(
  id: id,
  material: 'PLA',
  subtype: 'Basic',
  brand: 'Bambu Lab',
  colorName: 'Black',
  rgba: '000000FF',
  labelWeight: 1000,
  weightUsed: used,
  storageLocation: location,
);

const _petg = Spool(
  id: 9,
  material: 'PETG',
  brand: 'Polymaker',
  subtype: 'Translucent',
  colorName: 'Teal',
  labelWeight: 1000,
);

/// Three alike (21, 22, 23), one of the same in use and another kind.
final _shelf = InventoryState(
  spools: [
    _black(12, used: 340),
    for (final id in [21, 22, 23]) _black(id, location: 'Shelf $id'),
    _petg,
  ],
);

final _group = byLogId('inventory.spool_group');
final _member = byLogId('inventory.grouped_spool');

/// A spool's own tile; its id carries the material after the name.
final _tile = find.byWidgetPredicate(
  (w) =>
      w is Semantics &&
      RegExp(
        r'^inventory\.spool(\W|$)',
      ).hasMatch(w.properties.identifier ?? ''),
);
final _toggle = byLogId('inventory.group');

Future<_Shelf> _pump(
  WidgetTester tester, {
  InventoryState? state,
  Map<String, Object> prefs = const {'inventory_group_spools': true},
  double textScale = 1,
  double width = 400,
}) async {
  tester.view.physicalSize = Size(width, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(prefs);
  final preferences = await SharedPreferences.getInstance();
  final shelf = _Shelf(state ?? _shelf);
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const InventoryScreen()),
      GoRoute(
        path: '/inventory/stock',
        builder: (_, _) => const StockByColourScreen(),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: neverRetry,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        inventoryProvider.overrideWith(() => shelf),
        colorNameCatalogProvider.overrideWith((_) async => ColorCatalog.empty),
        noServerProfileOverride,
      ],
      child: plRouterApp(router, builder: textScaled(textScale)),
    ),
  );
  await settle(tester);
  return shelf;
}

void main() {
  testWidgets('a new install lists every spool, and the button folds them', (
    tester,
  ) async {
    await _pump(tester, prefs: const {});
    expect(_group, findsNothing);
    expect(_tile, findsNWidgets(5));

    await tester.tap(_toggle);
    await settle(tester);

    expect(_group, findsOneWidget);
    // The one in use and the PETG keep their own tiles.
    expect(_tile, findsNWidgets(2));
    expect(find.text('${pl.inventorySpoolCount(3)} · Black'), findsOneWidget);
    expect(find.text('3.00 kg'), findsOneWidget);
    // Spools are counted above the list, not rows.
    expect(find.text(pl.inventorySpoolCount(5)), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('inventory_group_spools'), isTrue);

    await tester.tap(_toggle);
    await settle(tester);
    expect(_group, findsNothing);
    expect(prefs.getBool('inventory_group_spools'), isFalse);
  });

  testWidgets('a group opens, leads to a spool and closes', (tester) async {
    await _pump(tester);
    expect(_member, findsNothing);

    await tester.tap(_group);
    await settle(tester);
    expect(_member, findsNWidgets(3));
    expect(find.text('Shelf 22'), findsOneWidget);

    await tester.tap(find.text('#22'));
    await settle(tester);
    expect(byLogId('sheet.spool_detail'), findsOneWidget);
    Navigator.of(
      tester.element(byLogId('sheet.spool_detail')),
      rootNavigator: true,
    ).pop();
    await settle(tester);

    await tester.tap(byLogId('inventory.group_expand'));
    await settle(tester);
    expect(_member, findsNothing);
  });

  testWidgets('folding again starts with every group closed', (tester) async {
    await _pump(tester);
    await tester.tap(_group);
    await settle(tester);
    expect(_member, findsNWidgets(3));
    await tester.tap(_toggle);
    await settle(tester);
    await tester.tap(_toggle);
    await settle(tester);
    expect(_group, findsOneWidget);
    expect(_member, findsNothing);
  });

  testWidgets('a group losing its first spool stays the row it was', (
    tester,
  ) async {
    final shelf = await _pump(tester);
    await tester.tap(_group);
    await settle(tester);
    final row = tester.state(find.byType(DashSectionReveal));

    shelf.put(
      InventoryState(
        spools: [
          for (final s in _shelf.spools)
            if (s.id != 21) s,
        ],
      ),
    );
    await settle(tester);
    expect(_member, findsNWidgets(2));
    expect(tester.state(find.byType(DashSectionReveal)), same(row));
  });

  testWidgets('a long press picks the whole group for a bulk action', (
    tester,
  ) async {
    final shelf = await _pump(tester);
    await tester.longPress(_group);
    await settle(tester);
    expect(find.text(pl.inventorySelectedCount(3)), findsOneWidget);

    await tester.tap(byLogId('inventory.bulk_menu'));
    await settle(tester);
    await tester.tap(find.text(pl.inventoryArchive));
    await settle(tester);
    await tester.tap(byLogId('inventory.bulk_confirm.confirm'));
    await settle(tester);
    expect(shelf.archived, [
      {21, 22, 23},
    ]);
  });

  testWidgets('part of a group can be picked, then all, then none', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(_group);
    await settle(tester);
    await tester.longPress(find.text('#21'));
    await settle(tester);
    expect(find.text(pl.inventorySelectedCount(1)), findsOneWidget);
    expect(find.byIcon(Icons.indeterminate_check_box), findsOneWidget);
    // A screen reader hears that only a part is picked.
    expect(
      tester.getSemantics(_group),
      isSemantics(
        isCheckStateMixed: true,
        isChecked: false,
        hasExpandedState: false,
      ),
    );
    // A tap on the row picks now, so the chevron says what is open.
    expect(
      tester.getSemantics(byLogId('inventory.group_expand')),
      isSemantics(isExpanded: true),
    );

    // While picking, a tap on a spool picks it instead of opening its card.
    await tester.tap(find.text('#22'));
    await settle(tester);
    expect(find.text(pl.inventorySelectedCount(2)), findsOneWidget);
    expect(byLogId('sheet.spool_detail'), findsNothing);

    await tester.tap(_group);
    await settle(tester);
    expect(find.text(pl.inventorySelectedCount(3)), findsOneWidget);
    expect(find.byIcon(Icons.indeterminate_check_box), findsNothing);

    // The chevron still opens and closes while picking.
    await tester.tap(byLogId('inventory.group_expand'));
    await settle(tester);
    expect(_member, findsNothing);
    expect(find.text(pl.inventorySelectedCount(3)), findsOneWidget);

    await tester.tap(_group);
    await settle(tester);
    expect(find.text(pl.navFilaments), findsOneWidget);
  });

  testWidgets('a picked spool stays picked when the list is folded', (
    tester,
  ) async {
    await _pump(tester, prefs: const {});
    await tester.longPress(_tile.at(1));
    await settle(tester);
    await tester.tap(_toggle);
    await settle(tester);
    expect(find.text(pl.inventorySelectedCount(1)), findsOneWidget);
    expect(find.byIcon(Icons.indeterminate_check_box), findsOneWidget);
  });

  testWidgets('a search that leaves one of a group shows that spool', (
    tester,
  ) async {
    await _pump(tester);
    await tester.enterText(byLogId('inventory.search'), 'Shelf 22');
    await settle(tester);
    expect(_group, findsNothing);
    expect(_tile, findsOneWidget);
  });

  testWidgets('an assigned spool stands beside its group', (tester) async {
    await _pump(
      tester,
      state: InventoryState(
        spools: _shelf.spools,
        assignments: const [
          SpoolAssignment(spoolId: 21, printerId: 1, amsId: 0, trayId: 0),
        ],
      ),
    );
    expect(find.text('${pl.inventorySpoolCount(2)} · Black'), findsOneWidget);
    expect(find.text('AMS-A · 1'), findsOneWidget);
  });

  testWidgets('the stock of each colour is a screen to come back from', (
    tester,
  ) async {
    final shelf = await _pump(tester);
    await tester.tap(byLogId('inventory.stock_by_colour'));
    await settle(tester);
    await settle(tester);

    expect(find.byType(StockByColourScreen), findsOneWidget);
    expect(find.text('Basic · Black'), findsOneWidget);
    // The one in use counts here: 660 g and three full ones.
    expect(
      find.text('${pl.inventorySpoolCount(4)} · Bambu Lab'),
      findsOneWidget,
    );
    expect(find.text('3.66 kg'), findsNWidgets(2));
    expect(find.text('${pl.inventorySpoolCount(5)} · 4.66 kg'), findsOneWidget);

    final before = shelf.refreshes;
    await tester.fling(find.text('Basic · Black'), const Offset(0, 1500), 1000);
    await settle(tester);
    expect(shelf.refreshes, before + 1);

    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await settle(tester);
    expect(find.byType(StockByColourScreen), findsNothing);
    expect(_group, findsOneWidget);
  });

  testWidgets('a shelf of archived spools has no stock', (tester) async {
    await _pump(
      tester,
      state: InventoryState(
        spools: const [Spool(id: 1, material: 'PLA', archivedAt: '2026-10-01')],
      ),
    );
    GoRouter.of(
      tester.element(find.byType(InventoryScreen)),
    ).push('/inventory/stock');
    await settle(tester);
    await settle(tester);
    expect(find.text(pl.inventoryEmpty), findsOneWidget);
  });

  for (final scale in [1.0, justUnderLargeTextScale, ...testTextScales]) {
    testWidgets('nothing overflows on a 320 dp phone at ${scale}x text', (
      tester,
    ) async {
      await _pump(
        tester,
        textScale: scale,
        width: 320,
        state: InventoryState(
          spools: [
            // In use, so the line above the list carries both of its counts.
            const Spool(
              id: 3,
              material: 'PLA',
              labelWeight: 1000,
              weightUsed: 900,
            ),
            for (final id in [1000, 1001])
              Spool(
                id: id,
                material: 'PLA-AERO-FOAM',
                subtype: 'Translucent',
                brand: 'Polymaker',
                colorName: 'Lavender Purple',
                labelWeight: 10000,
                storageLocation: 'Dry cabinet, upper shelf',
              ),
          ],
        ),
      );
      await tester.tap(byLogId('inventory.group_expand'));
      await settle(tester);
      await tester.longPress(_group);
      await settle(tester);
      expect(tester.takeException(), isNull);
      for (final text in [
        pl.inventorySpoolCount(3),
        'Polymaker PLA-AERO-FOAM Translucent',
        'Dry cabinet, upper shelf',
      ]) {
        // Room for a word, not a column of letters.
        expect(
          tester.getSize(find.text(text).first).width,
          greaterThan(50),
          reason: text,
        );
      }
      for (final id in [
        'inventory.group',
        'inventory.group_expand',
        'inventory.stock_by_colour',
      ]) {
        final size = tester.getSize(byLogId(id));
        expect(size.height, greaterThanOrEqualTo(48), reason: id);
        expect(size.width, greaterThanOrEqualTo(48), reason: id);
      }

      await tester.tap(byLogId('inventory.stock_by_colour'));
      await settle(tester);
      await settle(tester);
      expect(find.byType(StockByColourScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      if (scale <= justUnderLargeTextScale) return;
      // The weight went under the name, so the words of the name stay whole.
      expect(
        tester.getSize(find.text('Translucent · Lavender Purple')).width,
        greaterThan(140),
      );
    });
  }
}
