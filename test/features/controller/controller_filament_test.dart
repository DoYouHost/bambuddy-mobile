import 'package:bambuddy_mobile/core/ams/slot_addressing.dart';
import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/data/inventory_source.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/controller/controller_filament.dart';
import 'package:bambuddy_mobile/features/dashboard/providers.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:bambuddy_mobile/features/controller/scale_to_fit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';
import 'controller_harness.dart' show rolling, rollingChars, rollingFigures;

const _phone = Size(844, 390);

AmsTray _tray(int id, String type, String color, {int? remain = 80}) =>
    AmsTray(id: id, trayType: type, trayColor: color, remain: remain);

// An empty slot as the server sends one: the status route always carries the
// tray's state, and 9 is empty (a slot without it would read unconfigured).
const _empty = AmsTray(id: 3, state: 9);

const _serial = '01P00A123456789';

AmsUnit _unit(int id, {String? moduleType, int humidity = 24}) => AmsUnit(
  id: id,
  humidity: humidity,
  moduleType: moduleType,
  trays: [
    _tray(0, 'PLA', '1D1D1FFF', remain: 82),
    _tray(1, 'PLA', 'FF7A1AFF', remain: 64),
    _tray(2, 'PETG', 'F2F2F0FF', remain: 15),
    _empty,
  ],
);

PrinterStatus _status({
  List<AmsUnit>? ams,
  List<AmsTray>? external,
  int? trayNow,
  bool drying = false,
  Map<int, int>? sides,
  int? extruder,
  String state = 'IDLE',
  int printerId = 1,
}) => PrinterStatus(
  id: printerId,
  connected: true,
  state: state,
  ams: ams ?? [_unit(0)],
  vtTray: external,
  trayNow: trayNow,
  supportsDrying: drying,
  amsExtruderMap: sides,
  activeExtruder: extruder,
);

/// Live statuses the test can change, as the socket would.
class _Statuses extends PrinterStatusesNotifier {
  @override
  Map<int, PrinterStatus> build() => const {};

  void put(PrinterStatus status) => state = {...state, status.id: status};
}

/// The slot cards. Their identifier carries the material (`logTagMaterial`), so
/// they are found by prefix.
Finder slots() => find.byWidgetPredicate((w) {
  final id = w is Semantics ? w.properties.identifier ?? '' : '';
  return id.startsWith('controller.slot') && id != 'controller.slot_edit';
});

/// Fill and text colour of the enabled button tagged [id].
(Color?, Color?) _buttonColours(WidgetTester tester, String id) {
  final style = tester
      .widget<FilledButton>(
        find.descendant(
          of: byLogId(id),
          matching: find.byWidgetPredicate((w) => w is FilledButton),
        ),
      )
      .style!;
  return (
    style.backgroundColor!.resolve({}),
    style.foregroundColor!.resolve({}),
  );
}

(Color?, Color?) _dryStyle(WidgetTester tester) =>
    _buttonColours(tester, 'controller.dry');

/// Load is the reference: it is the button that follows the accent.
(Color?, Color?) _accentStyle(WidgetTester tester) =>
    _buttonColours(tester, 'controller.load');

void main() {
  late RecordingCommands commands;
  late _Statuses statuses;

  // The printer the screen is shown for; a test moves it to meet the screen
  // with another printer's units while its state is still there.
  late ValueNotifier<int> shown;

  Widget screen() => ValueListenableBuilder<int>(
    valueListenable: shown,
    builder: (_, id, _) => ControllerFilament(printerId: id),
  );

  Future<void> pump(
    WidgetTester tester,
    PrinterStatus status, {
    int? nozzleCount,
    Size size = _phone,
    String? serial,
    InventoryState? inventory,
    bool reflows = false,
    bool amsHtLoad = false,
    double? bareWidth,
    PrinterStatus? other,
  }) async {
    useLogicalWindow(tester, size);
    shown = ValueNotifier(1);
    addTearDown(shown.dispose);
    commands = RecordingCommands();
    statuses = _Statuses();
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    await pumpPhone(
      tester,
      Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          // Scaled as the screen scales its body, or, with [bareWidth], laid
          // out at that width as it is: `ScaleToFit` never lays a body out
          // narrower than 800 dp, so a narrow card needs it left out.
          child: bareWidth != null
              ? Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(width: bareWidth, child: screen()),
                )
              : ScaleToFit(reflows: reflows, child: screen()),
        ),
      ),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        noServerProfileOverride,
        printerCommandsRepositoryProvider.overrideWithValue(commands),
        inertHistorySupportOverrides.first,
        fixedDashboardOverride(
          DashboardState(
            printers: [
              PrinterWithStatus(
                printer: Printer(
                  id: 1,
                  name: 'P',
                  model: 'X1C',
                  nozzleCount: nozzleCount,
                  serialNumber: serial,
                ),
                status: status,
              ),
              if (other != null)
                PrinterWithStatus(
                  printer: Printer(id: other.id, name: 'Q', model: 'X1C'),
                  status: other,
                ),
            ],
          ),
        ),
        printerStatusesProvider.overrideWith(() => statuses),
        amsHtLoadProvider.overrideWithValue(AsyncData(amsHtLoad)),
        if (inventory != null) ...[
          inventoryProvider.overrideWith(() => FixedInventory(inventory)),
          inventoryBackendOverride(InventoryBackend.spoolman),
        ],
      ],
    );
    await tester.pump();
  }

  group('a unit', () {
    testWidgets('shows each slot with its material and what is left', (
      tester,
    ) async {
      await pump(tester, _status());

      expect(find.text('PLA'), findsNWidgets(2));
      expect(find.text('PETG'), findsOneWidget);
      expect(find.text(pl.traySlotEmpty), findsOneWidget);
      expect(find.text('82%'), findsOneWidget);
      expect(find.text('15%'), findsOneWidget);
      expect(slots(), findsNWidgets(4));
    });

    group('choosing a slot', () {
      /// The tilt of slot [i]'s spool: the rotation the wiggle applies.
      double tilt(WidgetTester tester, int i) {
        final wiggle = find
            .byWidgetPredicate((w) => w.runtimeType.toString() == '_Wiggle')
            .at(i);
        final box = tester.widget<Transform>(
          find.descendant(of: wiggle, matching: find.byType(Transform)).first,
        );
        return box.transform.entry(0, 1);
      }

      testWidgets('the number sits over the spool, not under it', (
        tester,
      ) async {
        await pump(tester, _status());

        // A Stack paints its last child on top: the corner mark comes last.
        final stack = tester.widget<Stack>(
          find
              .descendant(
                of: slots().first,
                matching: find.byWidgetPredicate(
                  (w) => w is Stack && w.children.any((c) => c is Positioned),
                ),
              )
              .first,
        );
        expect(stack.children.last, isA<Positioned>());
      });

      testWidgets('rocks the spool it chose, then it rests', (tester) async {
        await pump(tester, _status());
        // With nothing feeding the print, the first slot stands in as chosen.
        expect(tilt(tester, 0), 0, reason: 'not on first build');

        await tester.tap(slots().at(1));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        expect(tilt(tester, 1), isNot(0), reason: 'mid-wiggle');
        expect(tilt(tester, 0), 0, reason: 'only the chosen one');

        await tester.pump(const Duration(seconds: 1));
        expect(tilt(tester, 1), 0);
      });

      testWidgets('a tap on the chosen slot again does not rock it', (
        tester,
      ) async {
        await pump(tester, _status());
        await tester.tap(slots().at(1));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        await tester.tap(slots().at(1));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));

        expect(tilt(tester, 1), 0);
      });

      testWidgets('stays still for whoever turned animations off', (
        tester,
      ) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await pump(tester, _status());

        await tester.tap(slots().at(1));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));

        expect(tilt(tester, 1), 0);
      });
    });

    testWidgets('marks the slot that feeds the print', (tester) async {
      // Unit 0, slot 1 is global tray 1.
      await pump(tester, _status(trayNow: 1));

      expect(find.byTooltip(pl.ctrlNozzleActive), findsOneWidget);
    });

    testWidgets('a slot number sits in a round chip, active or not', (
      tester,
    ) async {
      await pump(tester, _status(trayNow: 1));

      for (final number in ['1', '2']) {
        final chip = find
            .ancestor(of: find.text(number), matching: find.byType(Container))
            .first;
        expect(tester.getSize(chip), const Size(32, 32), reason: number);
      }
    });

    testWidgets('marks nothing when nothing is loaded', (tester) async {
      await pump(tester, _status());

      expect(find.byTooltip(pl.ctrlNozzleActive), findsNothing);
    });

    testWidgets('shows its readings in the header', (tester) async {
      await pump(tester, _status());

      // Once in the rail, once in the header beside its drop icon.
      expect(find.text('24%'), findsNWidgets(2));
      expect(find.byIcon(Icons.water_drop_outlined), findsNWidgets(2));
    });

    testWidgets('labels its temperature with a thermometer', (tester) async {
      await pump(
        tester,
        _status(
          ams: [
            AmsUnit(id: 0, humidity: 24, temp: 28.4, trays: _unit(0).trays),
          ],
        ),
      );

      expect(find.text('28°C'), findsOneWidget);
      expect(find.byIcon(Icons.thermostat_outlined), findsOneWidget);
    });

    testWidgets('the pencil opens the card\'s own slot sheet for its slot', (
      tester,
    ) async {
      await pump(tester, _status());

      await tester.tap(byLogId('controller.slot_edit').at(1));
      await settle(tester);

      expect(find.text(amsSlotName(0, 1)), findsWidgets);
    });

    testWidgets('a tap on a slot chooses it and opens nothing', (tester) async {
      await pump(tester, _status());

      await tester.tap(slots().at(2));
      await settle(tester);

      expect(find.text(amsSlotName(0, 2)), findsNothing);
      await tester.tap(byLogId('controller.load'));
      await settle(tester);
      expect(commands.calls, ['amsLoad:1:2:-']);
    });
  });

  group('a spool without a tag', () {
    testWidgets('is found in Spoolman by the printer\'s serial and the slot', (
      tester,
    ) async {
      // The tag the server derives for slot 0 of unit 0 of this printer.
      final tag = fallbackSpoolTag(_serial, 0, 0)!;
      await pump(
        tester,
        _status(),
        serial: _serial,
        inventory: InventoryState(
          linkedTags: {
            tag: const LinkedSpool(id: 7, remaining: 250, filament: 1000),
          },
        ),
      );
      await tester.pump();

      // Spoolman's 25% wins over the tray's own 82%.
      expect(find.textContaining('25%'), findsOneWidget);
      expect(find.textContaining('82%'), findsNothing);
    });
  });

  group('the rail', () {
    testWidgets('a unit button is a real touch target, not a strip', (
      tester,
    ) async {
      await pump(tester, _status());

      expect(
        tester.getRect(byLogId('controller.filament_unit').first).height,
        greaterThanOrEqualTo(44),
      );
    });

    testWidgets('a unit shows its humidity at the size of a reading', (
      tester,
    ) async {
      await pump(tester, _status());

      final reading = tester.widget<Text>(
        find.descendant(
          of: byLogId('controller.filament_unit').first,
          matching: find.text('24%'),
        ),
      );
      // 11 dp in the tertiary ink was not legible from a stand.
      expect(reading.style!.fontSize, greaterThanOrEqualTo(13));
      expect(reading.style!.color!.a, 1, reason: 'the primary ink, not faded');

      // On the line of the name, not under it.
      final button = byLogId('controller.filament_unit').first;
      final name = tester.getRect(
        find.descendant(of: button, matching: find.text('AMS-A')),
      );
      final value = tester.getRect(
        find.descendant(of: button, matching: find.text('24%')),
      );
      expect(value.center.dy, closeTo(name.center.dy, 2));
      expect(value.left, greaterThan(name.right));
    });

    testWidgets('and a slot card is big enough to read', (tester) async {
      await pump(tester, _status());
      final small = tester.getRect(slots().first).size;

      await pump(tester, _status(), size: const Size(1280, 800));
      final large = tester.getRect(slots().first).size;

      expect(small.height, greaterThanOrEqualTo(120));
      expect(large.height, greaterThan(small.height));
    });
  });

  testWidgets('a dozen spools in one row ellipsize, they do not overflow', (
    tester,
  ) async {
    await pump(
      tester,
      PrinterStatus(
        id: 1,
        connected: true,
        state: 'IDLE',
        ams: const [],
        vtTray: [
          for (var i = 0; i < 12; i++)
            _tray(254 + i, 'PLA', 'FF7A1AFF', remain: 100),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(slots(), findsNWidgets(12));
    expect(tester.takeException(), isNull, reason: 'no overflow');
  });

  group('several units', () {
    final two = [_unit(0), _unit(1, humidity: 30)];

    testWidgets('are listed in a rail, one on screen at a time', (
      tester,
    ) async {
      await pump(tester, _status(ams: two));

      expect(byLogId('controller.filament_unit'), findsNWidgets(2));
      expect(slots(), findsNWidgets(4));
    });

    testWidgets('a tap on the rail switches to that unit', (tester) async {
      await pump(tester, _status(ams: two));
      expect(find.text('24%'), findsNWidgets(2), reason: 'rail and header');

      await tester.tap(byLogId('controller.filament_unit').at(1));
      await tester.pump();

      expect(find.text('30%'), findsNWidgets(2), reason: 'rail and header');
      expect(find.text('24%'), findsOneWidget, reason: 'the rail only');
    });

    testWidgets('switching units does not roll one unit into the other', (
      tester,
    ) async {
      await pump(tester, _status(ams: two));
      await tester.pumpAndSettle();

      await tester.tap(byLogId('controller.filament_unit').at(1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Humidity 24 to 30 is another unit's figure, not the same one changing.
      expect(find.text('30%'), findsNWidgets(2));
      expect(rolling(tester), isFalse);
    });

    testWidgets('a unit that goes away does not roll into the one beside it', (
      tester,
    ) async {
      await pump(tester, _status(ams: two));
      await tester.pumpAndSettle();

      // The rail's first tile was unit 0 (24 %) and is now unit 1 (30 %).
      statuses.put(_status(ams: [two[1]]));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(rolling(tester), isFalse, reason: 'one unit rolled into another');
      expect(find.text('30%'), findsNWidgets(2), reason: 'the rail and pane');
    });

    testWidgets('another printer\'s unit does not roll out of this one\'s', (
      tester,
    ) async {
      await pump(
        tester,
        _status(ams: [_unit(0)]),
        other: _status(ams: [_unit(0, humidity: 30)], printerId: 2),
      );
      await tester.pumpAndSettle();

      // The same screen, shown for printer 2, whose unit 0 reads 30 % humidity.
      shown.value = 2;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        rolling(tester),
        isFalse,
        reason: 'one printer rolled into another',
      );
      expect(find.text('30%'), findsNWidgets(2), reason: 'rail and pane');
    });

    testWidgets('a unit without an id never shares a key with one that has', (
      tester,
    ) async {
      // Unit 1 first, and a unit the server gave no id second, at index 1.
      await pump(
        tester,
        _status(
          ams: [
            _unit(1),
            AmsUnit(humidity: 40, trays: [_tray(0, 'PLA', '1D1D1FFF')]),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(byLogId('controller.filament_unit'), findsNWidgets(2));
    });

    testWidgets('survive the unit they were looking at going away', (
      tester,
    ) async {
      await pump(tester, _status(ams: two));
      await tester.tap(byLogId('controller.filament_unit').at(1));
      await tester.pump();

      statuses.put(_status(ams: [_unit(0)]));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('24%'), findsNWidgets(2), reason: 'back on unit 0');
    });
  });

  group('load and unload', () {
    testWidgets('act on the slot feeding the print until another is chosen', (
      tester,
    ) async {
      await pump(tester, _status(ams: [_unit(0), _unit(1)], trayNow: 1));

      await tester.tap(byLogId('controller.unload'));
      await settle(tester);
      expect(commands.calls, ['amsUnload:1:1']);
    });

    testWidgets('address a slot of the second unit by its global number', (
      tester,
    ) async {
      await pump(tester, _status(ams: [_unit(0), _unit(1)]));
      await tester.tap(byLogId('controller.filament_unit').at(1));
      await tester.pump();

      await tester.tap(slots().at(3));
      await tester.pump();
      await tester.tap(byLogId('controller.load'));
      await settle(tester);

      expect(commands.calls, ['amsLoad:1:7:-']);
    });

    testWidgets('address a slot by its tray id when the unit reports only '
        'some', (tester) async {
      // `amsHelpers.ts::trayForSlot`: an AMS reporting slots 2 and 4 alone has
      // them at list positions 0 and 1, which are not the slots.
      await pump(
        tester,
        _status(
          ams: [
            AmsUnit(
              id: 0,
              trays: [
                _tray(1, 'PLA', 'FF7A1AFF', remain: 64),
                _tray(3, 'PETG', 'F2F2F0FF', remain: 15),
              ],
            ),
          ],
        ),
      );

      for (final number in ['2', '4']) {
        expect(
          find.descendant(of: slots(), matching: find.text(number)),
          findsOneWidget,
          reason: number,
        );
      }
      await tester.tap(slots().at(1));
      await tester.pump();
      await tester.tap(byLogId('controller.load'));
      await settle(tester);

      expect(commands.calls, ['amsLoad:1:3:-']);
    });

    testWidgets('are off while printing and say why', (tester) async {
      await pump(tester, _status(state: 'RUNNING'));

      // A lock on each button, and the reason on its tooltip.
      expect(find.byTooltip(pl.amsActionsWhilePrinting), findsNWidgets(2));
      for (final id in ['controller.load', 'controller.unload']) {
        expect(
          find.descendant(
            of: byLogId(id),
            matching: find.byIcon(Icons.lock_outline),
          ),
          findsOneWidget,
        );
      }
      await tester.tap(byLogId('controller.load'));
      await tester.tap(byLogId('controller.unload'));
      await settle(tester);

      expect(commands.calls, isEmpty);
    });

    testWidgets('take the theme accent, not a colour of their own', (
      tester,
    ) async {
      await pump(tester, _status(state: 'PAUSE'));
      final t = DashTokens.of(tester.element(find.byType(ControllerFilament)));

      for (final id in ['controller.load', 'controller.unload']) {
        final fill = tester
            .widget<FilledButton>(
              find.descendant(
                of: byLogId(id),
                matching: find.byWidgetPredicate((w) => w is FilledButton),
              ),
            )
            .style!
            .backgroundColor!
            .resolve({});
        expect(fill, t.accent.withValues(alpha: DashAlpha.wash), reason: id);
      }
    });

    testWidgets('are on again while paused, for a runout', (tester) async {
      await pump(tester, _status(state: 'PAUSE'));

      expect(find.byTooltip(pl.amsActionsWhilePrinting), findsNothing);
      expect(find.byIcon(Icons.lock_outline), findsNothing);
      await tester.tap(byLogId('controller.load'));
      await settle(tester);

      expect(commands.calls, ['amsLoad:1:0:-']);
    });

    testWidgets('load an AMS-HT by its unit id where the server takes it', (
      tester,
    ) async {
      await pump(tester, _status(ams: [_unit(128)]), amsHtLoad: true);

      await tester.tap(byLogId('controller.load'));
      await settle(tester);

      expect(commands.calls, ['amsLoad:1:128:-']);
    });

    testWidgets('are not offered on a slot with no global number (AMS-HT)', (
      tester,
    ) async {
      await pump(tester, _status(ams: [_unit(128)]));

      expect(byLogId('controller.load'), findsNothing);
      expect(byLogId('controller.unload'), findsNothing);
    });

    testWidgets('an AMS 3H slot loads by 28 + slot', (tester) async {
      await pump(tester, _status(ams: [_unit(32)]));

      await tester.tap(byLogId('controller.load'));
      await settle(tester);

      expect(commands.calls, ['amsLoad:1:28:-']);
    });

    testWidgets("a rack printer's input is not loaded, not even 254", (
      tester,
    ) async {
      // The AMS 3H makes it a rack printer, where 254 is input Ext-2, not a
      // holder side; the web offers no load there.
      await pump(
        tester,
        _status(ams: [_unit(32)], external: [_tray(254, 'TPU', '2E6FD8FF')]),
      );
      await tester.tap(byLogId('controller.filament_unit').at(1));
      await tester.pump();

      expect(find.text('TPU'), findsOneWidget);
      expect(byLogId('controller.load'), findsNothing);
      expect(byLogId('controller.unload'), findsNothing);
    });

    testWidgets("the pencil names a rack printer's input Ext-n, with no load", (
      tester,
    ) async {
      await pump(
        tester,
        _status(ams: [_unit(32)], external: [_tray(254, 'TPU', '2E6FD8FF')]),
      );
      await tester.tap(byLogId('controller.filament_unit').at(1));
      await tester.pump();
      await tester.tap(byLogId('controller.slot_edit'));
      await settle(tester);

      expect(find.textContaining('Ext-2'), findsWidgets);
      expect(byLogId('assign_spool.ams_load'), findsNothing);
      expect(byLogId('assign_spool.ams_unload'), findsNothing);
    });

    testWidgets('load the external spool by its holder number', (tester) async {
      await pump(tester, _status(external: [_tray(254, 'TPU', '2E6FD8FF')]));
      await tester.tap(byLogId('controller.filament_unit').at(1));
      await tester.pump();

      await tester.tap(byLogId('controller.load'));
      await settle(tester);

      expect(commands.calls, ['amsLoad:1:254:-']);
    });
  });

  group('a slot holding a spool the printer cannot name', () {
    testWidgets('reads unconfigured, or the spool assigned to it', (
      tester,
    ) async {
      await pump(
        tester,
        _status(
          ams: [
            AmsUnit(
              id: 0,
              trays: [
                _tray(0, 'PLA', '1D1D1FFF'),
                const AmsTray(id: 1, exists: true),
                const AmsTray(id: 2, exists: true),
                const AmsTray(id: 3, exists: false),
              ],
            ),
          ],
        ),
        inventory: InventoryState(
          spools: [Spool(id: 7, material: 'PETG', rgba: '0178BFFF')],
          assignments: const [
            SpoolAssignment(spoolId: 7, printerId: 1, amsId: 0, trayId: 2),
          ],
        ),
      );
      expect(find.text(pl.traySlotUnconfigured), findsOneWidget);
      expect(find.text('PETG'), findsOneWidget);
      expect(find.text(pl.traySlotEmpty), findsOneWidget);
    });
  });

  group('a P3C', () {
    final ams3p = AmsUnit(
      id: 33,
      amsType: 7,
      humidity: 27,
      trays: [
        for (var slot = 0; slot < 7; slot++)
          _tray(slot, slot == 4 ? 'PETG' : 'PLA', 'DE4343FF'),
      ],
    );
    Finder card(String number) =>
        find.ancestor(of: find.text(number), matching: slots());

    for (final scale in testTextScales) {
      testWidgets('lays the AMS 3P out as the unit, two rows, at text scale '
          '$scale', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pump(
          tester,
          _status(ams: [ams3p]),
          size: scale > 1 ? const Size(891, 450) : _phone,
          reflows: scale > 1,
        );
        expect(tester.takeException(), isNull);

        expect(slots(), findsNWidgets(7));
        final rects = [
          for (var n = 1; n <= 7; n++) tester.getRect(card('$n').first),
        ];
        // 2-4-6 behind 1-3-5-7, half a slot in.
        final [one, two, three, ...] = rects;
        expect(two.bottom, lessThanOrEqualTo(one.top));
        expect(two.left, greaterThan(one.left));
        expect(two.left, lessThan(three.left));
        expect(rects.map((r) => r.top).toSet(), hasLength(2));
        // Wide enough to name the material, as on the AMS 3H.
        expect(rects.first.width, greaterThan(60));
        // And the material is not cut off.
        for (final text in tester.renderObjectList<RenderParagraph>(
          find.descendant(of: slots(), matching: find.text('PLA')),
        )) {
          expect(text.didExceedMaxLines, isFalse);
        }
      });
    }
  });

  group('an H3C', () {
    final ams3h = AmsUnit(
      id: 32,
      amsType: 6,
      humidity: 33,
      dryerSlots: const [5, 7],
      trays: [
        for (var slot = 0; slot < 9; slot++)
          _tray(slot, slot == 4 ? 'PETG' : 'PLA', 'DE4343FF'),
      ],
    );
    Finder card(String number) =>
        find.ancestor(of: find.text(number), matching: slots());

    for (final scale in testTextScales) {
      testWidgets('lays the AMS 3H out as the unit, two rows, at text scale '
          '$scale', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pump(
          tester,
          _status(ams: [ams3h]),
          size: scale > 1 ? const Size(891, 450) : _phone,
          reflows: scale > 1,
        );
        expect(tester.takeException(), isNull);

        expect(slots(), findsNWidgets(9));
        final one = tester.getRect(card('1').first);
        final two = tester.getRect(card('2').first);
        final three = tester.getRect(card('3').first);
        // 2 behind 1 and 3, half a slot in.
        expect(two.bottom, lessThanOrEqualTo(one.top));
        expect(two.left, greaterThan(one.left));
        expect(two.left, lessThan(three.left));
        expect(one.top, three.top);
        // Wide enough to name the material.
        expect(one.width, greaterThan(60));
      });
    }

    testWidgets('tints the dryer slots', (tester) async {
      await pump(tester, _status(ams: [ams3h]));
      final t = DashTokens.of(tester.element(slots().first));
      // The card's own Material is the nearest one around its slot tag.
      Color? fill(String n) => tester
          .widget<Material>(
            find
                .ancestor(of: card(n).first, matching: find.byType(Material))
                .first,
          )
          .color;
      expect(fill('6'), t.accentOrange.withValues(alpha: DashAlpha.faint));
      expect(fill('8'), fill('6'));
      expect(fill('5'), t.subCard);
    });

    testWidgets('lists only loaded inputs, as Ext-n, Ext-1 first', (
      tester,
    ) async {
      await pump(
        tester,
        _status(
          ams: [ams3h],
          external: [
            _tray(250, 'TPU', '2E6FD8FF'),
            const AmsTray(id: 251),
            _tray(255, 'PETG', 'FFFFFFFF'),
          ],
        ),
      );
      await tester.tap(byLogId('controller.filament_unit').at(1));
      await tester.pump();

      expect(find.text(pl.externalInputs), findsWidgets);
      expect(slots(), findsNWidgets(2));
      expect(
        tester.getRect(find.text('Ext-1')).left,
        lessThan(tester.getRect(find.text('Ext-6')).left),
      );
    });

    testWidgets(
      'an input that goes away does not roll into the one beside it',
      (tester) async {
        await pump(
          tester,
          _status(
            ams: [ams3h],
            external: [
              _tray(250, 'TPU', '2E6FD8FF', remain: 80),
              _tray(252, 'PLA', 'FF7A1AFF', remain: 60),
              _tray(255, 'PETG', 'FFFFFFFF', remain: 40),
            ],
          ),
        );
        await tester.tap(byLogId('controller.filament_unit').at(1));
        await tester.pumpAndSettle();
        expect(find.text('80%'), findsOneWidget, reason: 'the first input');
        expect(find.text('40%'), findsOneWidget, reason: 'the second input');

        // The first card was the 80 % spool and is now the 60 % one.
        statuses.put(
          _status(
            ams: [ams3h],
            external: [
              _tray(252, 'PLA', 'FF7A1AFF', remain: 60),
              _tray(255, 'PETG', 'FFFFFFFF', remain: 40),
            ],
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('80%'), findsNothing);
        expect(
          rolling(tester),
          isFalse,
          reason: 'one input rolled into another',
        );
      },
    );

    testWidgets('keeps an empty input that has a spool assigned', (
      tester,
    ) async {
      // Input 251 (Ext-5, tray 6) is empty, but a spool is assigned to it: the
      // tile stays so the assignment can be seen and undone.
      await pump(
        tester,
        _status(
          ams: [ams3h],
          external: [for (var id = 247; id <= 255; id++) AmsTray(id: id)],
        ),
        inventory: InventoryState(
          spools: [Spool(id: 7, material: 'PETG')],
          assignments: const [
            SpoolAssignment(spoolId: 7, printerId: 1, amsId: 255, trayId: 6),
          ],
        ),
      );
      await tester.tap(byLogId('controller.filament_unit').at(1));
      await tester.pump();

      expect(slots(), findsOneWidget);
      expect(find.text('Ext-5'), findsOneWidget);
    });

    testWidgets('an AMS unit reporting no trays is not called the inputs', (
      tester,
    ) async {
      await pump(
        tester,
        _status(
          ams: [const AmsUnit(id: 32, amsType: 6, trays: [])],
          external: [for (var id = 247; id <= 255; id++) AmsTray(id: id)],
        ),
      );
      expect(find.text(pl.externalInputsEmpty(9)), findsNothing);
      expect(find.text('—'), findsOneWidget);
    });

    testWidgets('says so when none of the inputs is loaded', (tester) async {
      await pump(
        tester,
        _status(
          ams: [ams3h],
          external: [for (var id = 247; id <= 255; id++) AmsTray(id: id)],
        ),
      );
      await tester.tap(byLogId('controller.filament_unit').at(1));
      await tester.pump();

      expect(slots(), findsNothing);
      expect(find.text(pl.externalInputsEmpty(9)), findsOneWidget);
    });
  });

  group('the external spool', () {
    testWidgets('is a unit of its own in the rail', (tester) async {
      await pump(tester, _status(external: [_tray(254, 'TPU', '2E6FD8FF')]));

      expect(byLogId('controller.filament_unit'), findsNWidgets(2));

      await tester.tap(byLogId('controller.filament_unit').at(1));
      await tester.pump();

      expect(find.text('TPU'), findsOneWidget);
      expect(find.text(pl.externalSpool), findsWidgets);
    });

    testWidgets('is marked when it feeds the print', (tester) async {
      // Holder 254 is the external spool of the only nozzle.
      await pump(
        tester,
        _status(external: [_tray(254, 'TPU', '2E6FD8FF')], trayNow: 254),
      );
      await tester.tap(byLogId('controller.filament_unit').at(1));
      await tester.pump();

      expect(find.byTooltip(pl.ctrlNozzleActive), findsOneWidget);
      // With no name to show, a tick in a round chip.
      expect(
        tester.getSize(
          find.descendant(
            of: find.byTooltip(pl.ctrlNozzleActive),
            matching: find.byType(Container),
          ),
        ),
        const Size(32, 32),
      );
    });

    testWidgets('is not marked while another slot feeds the print', (
      tester,
    ) async {
      await pump(
        tester,
        _status(external: [_tray(254, 'TPU', '2E6FD8FF')], trayNow: 1),
      );
      await tester.tap(byLogId('controller.filament_unit').at(1));
      await tester.pump();

      expect(find.byTooltip(pl.ctrlNozzleActive), findsNothing);
    });

    testWidgets('is absent when the printer has none', (tester) async {
      await pump(tester, _status());

      expect(find.text(pl.externalSpool), findsNothing);
    });
  });

  group('drying', () {
    testWidgets('belongs to the unit, in its header, not with the slots', (
      tester,
    ) async {
      await pump(
        tester,
        _status(ams: [_unit(0, moduleType: 'n3f')], drying: true),
      );

      final dry = tester.getRect(byLogId('controller.dry'));
      expect(dry.bottom, lessThan(tester.getRect(slots().first).top));
      expect(
        dry.right,
        closeTo(tester.getRect(slots().last).right, 0.5),
        reason: 'at the right edge, in line with the last slot',
      );
    });

    testWidgets('is offered on a module that can dry, on a printer that can', (
      tester,
    ) async {
      await pump(
        tester,
        _status(ams: [_unit(0, moduleType: 'n3f')], drying: true),
      );

      expect(byLogId('controller.dry'), findsOneWidget);
    });

    testWidgets('is not offered on a module that cannot', (tester) async {
      await pump(tester, _status(drying: true));

      expect(byLogId('controller.dry'), findsNothing);
    });

    testWidgets('is not offered by a printer that cannot', (tester) async {
      await pump(tester, _status(ams: [_unit(0, moduleType: 'n3f')]));

      expect(byLogId('controller.dry'), findsNothing);
    });

    testWidgets('takes the theme accent, like Load and Unload', (tester) async {
      await pump(
        tester,
        _status(ams: [_unit(0, moduleType: 'n3f')], drying: true),
      );

      expect(_dryStyle(tester), _accentStyle(tester));
    });

    testWidgets('opens the drying sheet', (tester) async {
      await pump(
        tester,
        _status(ams: [_unit(0, moduleType: 'n3f')], drying: true),
      );

      await tester.tap(byLogId('controller.dry'));
      await settle(tester);

      expect(find.text(pl.ctrlDryStart), findsOneWidget);
    });
  });

  group('two nozzles', () {
    testWidgets('say which side a unit feeds', (tester) async {
      await pump(
        tester,
        _status(ams: [_unit(0), _unit(1)], sides: {0: 1, 1: 0}, extruder: 0),
        nozzleCount: 2,
      );

      expect(
        find.text(pl.extruderLeft),
        findsOneWidget,
        reason: 'unit 0 feeds the left head',
      );
      expect(find.text(pl.extruderRight), findsNothing);
    });

    testWidgets(
      'mark an external spool\'s side with a letter, and tell a reader in words',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pump(
          tester,
          _status(
            external: [
              _tray(254, 'TPU', '2E6FD8FF'),
              _tray(255, 'PLA', 'FF8A3DFF'),
            ],
          ),
          nozzleCount: 2,
        );
        await tester.tap(byLogId('controller.filament_unit').last);
        await tester.pump();

        // Drawn as one letter in a round mark, which does not cover the spool.
        for (final mark in [pl.extruderLeftShort, pl.extruderRightShort]) {
          final text = find.descendant(of: slots(), matching: find.text(mark));
          expect(text, findsOneWidget, reason: mark);
          final pill = find
              .ancestor(of: text, matching: find.byType(Container))
              .first;
          expect(tester.getSize(pill).width, lessThan(2 * DashSpace.xxl));
        }
        expect(find.text(pl.extruderLeft), findsNothing);
        expect(find.text(pl.extruderRight), findsNothing);
        // Said as the whole word.
        expect(find.bySemanticsLabel(RegExp(pl.extruderLeft)), findsOneWidget);
        expect(find.bySemanticsLabel(RegExp(pl.extruderRight)), findsOneWidget);
        handle.dispose();
      },
    );

    testWidgets('say nothing of sides on one nozzle', (tester) async {
      await pump(tester, _status(sides: {0: 1}));

      expect(find.text(pl.extruderLeft), findsNothing);
      expect(find.text(pl.extruderRight), findsNothing);
    });
  });

  group('a printer with nothing loaded at all', () {
    testWidgets('shows a dash, not an error', (tester) async {
      await pump(tester, _status(ams: const []));

      expect(find.text('—'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('the layout', () {
    for (final size in const [
      Size(844, 390),
      Size(740, 320),
      Size(1280, 800),
    ]) {
      testWidgets('the spools fill their cards at ${size.width.round()}x'
          '${size.height.round()}', (tester) async {
        await pump(tester, _status(trayNow: 1, state: 'RUNNING'), size: size);
        await tester.pump();

        final cards = slots();
        expect(cards, findsNWidgets(4));
        final spools = [
          for (var i = 0; i < 4; i++)
            tester.getRect(
              find.descendant(
                of: cards.at(i),
                matching: find.byType(SvgPicture),
              ),
            ),
        ];
        // One size on the cards that say the same, and never smaller than 84 dp,
        // which reads from a stand. The empty slot has no facts line, so its
        // spool takes that line: the card is filled to its bottom edge.
        for (final spool in spools.take(3)) {
          expect(spool.width, closeTo(spools.first.width, 0.5));
          expect(spool.height, closeTo(spools.first.height, 0.5));
        }
        expect(spools.last.height, greaterThan(spools.first.height));
        expect(spools.first.height, greaterThanOrEqualTo(84));
        // Nothing hangs in a corner of the card: the last line sits within a
        // small margin of its bottom.
        final card = tester.getRect(cards.at(1));
        final last = tester.getRect(
          find.descendant(of: cards.at(1), matching: find.textContaining('%')),
        );
        expect(card.bottom - last.bottom, lessThanOrEqualTo(DashSpace.lg));
      });
    }

    for (final size in const [
      Size(844, 390),
      Size(1229, 540),
      Size(740, 320),
      Size(1280, 800),
    ]) {
      testWidgets('fits ${size.width.round()}x${size.height.round()} without '
          'scrolling', (tester) async {
        await pump(
          tester,
          _status(
            ams: [for (var i = 0; i < 4; i++) _unit(i)],
            external: [_tray(254, 'TPU', '2E6FD8FF')],
            trayNow: 1,
            // Printing: the lock's line sits under Load and Unload and takes
            // its height from the cards.
            state: 'RUNNING',
          ),
          size: size,
          // Every slot linked to a spool, so each card carries its grams line
          // as well, the tallest card there is.
          serial: _serial,
          inventory: InventoryState(
            linkedTags: {
              for (var unit = 0; unit < 4; unit++)
                for (var slot = 0; slot < 4; slot++)
                  fallbackSpoolTag(_serial, unit, slot)!: const LinkedSpool(
                    id: 7,
                    remaining: 880,
                    filament: 1000,
                  ),
            },
          ),
        );

        expect(
          find.descendant(
            of: find.byType(ControllerFilament),
            matching: find.byType(Scrollable),
          ),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      });
    }

    group('a card at a large text size', () {
      /// For every slot card that has both facts, where its percentage and its
      /// grams are drawn.
      Iterable<({Rect percent, Rect grams})> facts(WidgetTester tester) sync* {
        for (var i = 0; i < slots().evaluate().length; i++) {
          Rect? rect(RegExp pattern) {
            final found = find.descendant(
              of: slots().at(i),
              matching: find.byWidgetPredicate(
                (w) => w is DashRollingText && pattern.hasMatch(w.data),
              ),
            );
            return found.evaluate().isEmpty ? null : tester.getRect(found);
          }

          final percent = rect(RegExp(r'^\d+%$'));
          final grams = rect(RegExp(r'^( · )?\d+\s?g$'));
          if (percent != null && grams != null) {
            yield (percent: percent, grams: grams);
          }
        }
      }

      Future<void> pumpLinked(
        WidgetTester tester,
        double scale,
        Size size,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pump(
          tester,
          _status(ams: [_unit(0)], trayNow: 1),
          size: size,
          serial: _serial,
          // As the screen lays it out: the box does not grow with the text.
          reflows: true,
          inventory: InventoryState(
            linkedTags: {
              for (var slot = 0; slot < 4; slot++)
                fallbackSpoolTag(_serial, 0, slot)!: const LinkedSpool(
                  id: 7,
                  remaining: 880,
                  filament: 1000,
                ),
            },
          ),
        );
        // The grams arrive after the first frame (the inventory loads
        // separately): read the card once they are there.
        await tester.pumpAndSettle();
      }

      Future<void> pumpLarge(
        WidgetTester tester,
        PrinterStatus status, {
        int? nozzleCount,
      }) {
        tester.platformDispatcher.textScaleFactorTestValue =
            testTextScales.first;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        return pump(
          tester,
          status,
          size: const Size(891, 450),
          reflows: true,
          nozzleCount: nozzleCount,
        );
      }

      testWidgets('drop the unit\'s header, the row of units says it', (
        tester,
      ) async {
        await pumpLarge(tester, _status(ams: [_unit(0), _unit(1)]));

        // Once, in the row; at the normal size also in the header.
        expect(find.text('AMS-A'), findsOneWidget);
      });

      testWidgets('keep the unit\'s temperature, in the row', (tester) async {
        await pumpLarge(
          tester,
          _status(
            ams: [
              AmsUnit(id: 0, humidity: 24, temp: 28.4, trays: _unit(0).trays),
            ],
          ),
        );

        expect(find.text('28°C'), findsOneWidget);
      });

      for (final scale in testTextScales) {
        for (final units in [1, 2]) {
          testWidgets('name $units units in full, sharing the row, at $scale x '
              'text', (tester) async {
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            await pump(
              tester,
              _status(
                ams: [
                  for (var id = 0; id < units; id++)
                    AmsUnit(
                      id: id,
                      humidity: 24,
                      temp: 28.4,
                      trays: _unit(id).trays,
                    ),
                ],
                sides: units == 2 ? {0: 1, 1: 0} : null,
              ),
              size: const Size(891, 450),
              reflows: true,
              nozzleCount: units,
            );

            final tiles = byLogId('controller.filament_unit');
            for (var i = 0; i < units; i++) {
              final name = tester.renderObject<RenderParagraph>(
                find.descendant(
                  of: tiles.at(i),
                  matching: find.textContaining('AMS-'),
                ),
              );
              expect(name.didExceedMaxLines, isFalse);
            }
            // Together they reach from one edge of the slots to the other.
            expect(
              tester.getRect(tiles.first).left,
              closeTo(tester.getRect(slots().first).left, 1),
            );
            expect(
              tester.getRect(tiles.last).right,
              closeTo(tester.getRect(slots().last).right, 1),
            );
          });
        }
      }

      testWidgets('scroll once there are more units than the row holds, each '
          'still named in full and chosen by a tap', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue =
            testTextScales.last;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pump(
          tester,
          _status(
            ams: [
              for (var id = 0; id < 8; id++)
                AmsUnit(
                  id: id,
                  humidity: 24,
                  temp: 28.4,
                  trays: _unit(id).trays,
                ),
            ],
            sides: {for (var id = 0; id < 8; id++) id: id % 2},
          ),
          size: const Size(891, 450),
          reflows: true,
          nozzleCount: 2,
        );

        final tiles = byLogId('controller.filament_unit');
        final row = tester.getRect(slots().last).right;
        expect(tester.getRect(tiles.last).left, greaterThan(row));
        await tester.ensureVisible(tiles.last);
        await tester.pumpAndSettle();
        expect(tester.getRect(tiles.last).right, closeTo(row, 1));
        final name = find.descendant(
          of: tiles.last,
          matching: find.textContaining('AMS-'),
        );
        expect(
          tester.renderObject<RenderParagraph>(name).didExceedMaxLines,
          isFalse,
        );

        await tester.tap(tiles.last);
        await tester.pumpAndSettle();

        expect(tester.getSemantics(tiles.last), isSemantics(isSelected: true));
        expect(tester.getRect(tiles.last).right, closeTo(row, 1));
        expect(tester.takeException(), isNull);
      });

      testWidgets('keep Drying, in the row with the slot\'s buttons', (
        tester,
      ) async {
        await pumpLarge(
          tester,
          _status(ams: [_unit(0, moduleType: 'n3f')], drying: true),
        );

        final dry = byLogId('controller.dry');
        expect(dry, findsOneWidget);
        expect(
          tester.getRect(dry).top,
          closeTo(tester.getRect(byLogId('controller.load')).top, 0.5),
        );
      });

      testWidgets('keep Drying in the theme accent', (tester) async {
        await pumpLarge(
          tester,
          _status(ams: [_unit(0, moduleType: 'n3f')], drying: true),
        );

        expect(_dryStyle(tester), _accentStyle(tester));
      });

      testWidgets('mark which head a unit feeds on the unit itself', (
        tester,
      ) async {
        await pumpLarge(
          tester,
          _status(ams: [_unit(0), _unit(1)], sides: {0: 1, 1: 0}),
          nozzleCount: 2,
        );

        expect(find.text(pl.extruderLeftShort), findsOneWidget);
        expect(find.text(pl.extruderRightShort), findsOneWidget);
      });

      testWidgets('keeps the percentage and the grams on one line at 150%', (
        tester,
      ) async {
        await pumpLinked(tester, 1.5, _phone);

        final cards = facts(tester).toList();
        expect(cards, isNotEmpty);
        for (final card in cards) {
          // Side by side: the same line.
          expect(card.grams.center.dy, closeTo(card.percent.center.dy, 2));
          expect(card.grams.left, greaterThan(card.percent.right - 1));
        }
      });

      for (final scale in [1.0, testTextScales.last]) {
        testWidgets('grams arriving after the percentage roll nothing of their '
            'own at $scale x text', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await pump(
            tester,
            _status(ams: [_unit(0)], trayNow: 1),
            size: const Size(891, 450),
            serial: _serial,
            reflows: true,
            inventory: InventoryState(
              linkedTags: {
                for (var slot = 0; slot < 4; slot++)
                  fallbackSpoolTag(_serial, 0, slot)!: const LinkedSpool(
                    id: 7,
                    remaining: 880,
                    filament: 1000,
                  ),
              },
            ),
          );
          // The first frame has the percentage alone; the grams join it.
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          expect(
            find.textContaining('880'),
            findsWidgets,
            reason: 'they arrived',
          );
          // The inventory also knows each spool is at 88%, not the tray's 82,
          // 64 and 15: those figures changed and roll (82 to 88 moves one
          // digit). The grams joined them and move nothing.
          expect(
            rollingFigures(tester),
            unorderedEquals([('88%', '8'), ('88%', '88'), ('88%', '88')]),
          );
        });
      }

      testWidgets('a card too narrow for both facts cuts the grams, not the '
          'layout', (tester) async {
        final inventory = InventoryState(
          linkedTags: {
            for (var slot = 0; slot < 4; slot++)
              fallbackSpoolTag(_serial, 0, slot)!: const LinkedSpool(
                id: 7,
                remaining: 880,
                filament: 1000,
              ),
          },
        );
        Future<({double percent, double grams})> widths(double width) async {
          await pump(
            tester,
            _status(ams: [_unit(0)], trayNow: 1),
            size: const Size(900, 390),
            serial: _serial,
            inventory: inventory,
            bareWidth: width,
          );
          await tester.pumpAndSettle();
          double of(RegExp pattern) => tester
              .getSize(
                find
                    .descendant(
                      of: slots().first,
                      matching: find.byWidgetPredicate(
                        (w) => w is DashRollingText && pattern.hasMatch(w.data),
                      ),
                    )
                    .first,
              )
              .width;
          return (percent: of(RegExp(r'^\d+%$')), grams: of(RegExp(r'g$')));
        }

        final full = await widths(900);
        var cut = false;
        for (final width in [600.0, 520.0, 460.0, 420.0]) {
          final now = await widths(width);
          expect(
            tester.takeException(),
            isNull,
            reason: 'no overflow at $width',
          );
          expect(now.percent, full.percent, reason: 'whole at $width');
          cut = cut || now.grams < full.grams;
        }
        expect(
          cut,
          isTrue,
          reason: 'the grams gave way somewhere in the range',
        );
      });

      testWidgets('fills each card to its bottom edge, whatever it lacks', (
        tester,
      ) async {
        await pumpLinked(tester, 2.0, const Size(891, 450));

        for (var i = 0; i < 4; i++) {
          final card = tester.getRect(slots().at(i));
          // The lowest thing in the card: the facts, or the name of an empty
          // slot. No blank line is kept under it.
          var lowest = 0.0;
          for (final e
              in find
                  .descendant(of: slots().at(i), matching: find.byType(Text))
                  .evaluate()) {
            final text = (e.widget as Text).data ?? '';
            if (text.replaceAll('\u00A0', '').trim().isEmpty) continue;
            final bottom = tester.getRect(find.byWidget(e.widget)).bottom;
            if (bottom > lowest) lowest = bottom;
          }
          expect(
            card.bottom - lowest,
            lessThanOrEqualTo(DashSpace.lg),
            reason: 'card $i',
          );
        }
      });

      testWidgets('puts them on two where the fullest spool would not fit', (
        tester,
      ) async {
        await pumpLinked(tester, 2.0, const Size(891, 450));

        final cards = facts(tester).toList();
        expect(cards, isNotEmpty);
        for (final card in cards) {
          // One under the other: the grams start below the percentage.
          expect(card.grams.top, greaterThanOrEqualTo(card.percent.bottom - 1));
        }
      });
    });
  });

  group('the figures of a unit', () {
    AmsUnit unit({int humidity = 24, int remain = 82}) => AmsUnit(
      id: 0,
      humidity: humidity,
      trays: [
        _tray(0, 'PLA', '1D1D1FFF', remain: remain),
        _tray(1, 'PLA', 'FF7A1AFF', remain: 64),
        _tray(2, 'PETG', 'F2F2F0FF', remain: 15),
        _empty,
      ],
    );

    Future<void> change(WidgetTester tester, PrinterStatus next) async {
      statuses.put(next);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }

    testWidgets('roll the digit of what is left in a slot', (tester) async {
      await pump(tester, _status(ams: [unit()]));
      await tester.pumpAndSettle();
      expect(find.text('82%'), findsOneWidget);

      await change(tester, _status(ams: [unit(remain: 81)]));
      expect(rollingChars(tester), {'81%': '1'});

      await tester.pumpAndSettle();
      expect(find.text('81%'), findsOneWidget);
      expect(rolling(tester), isFalse);
    });

    testWidgets('roll the humidity of the unit', (tester) async {
      await pump(tester, _status(ams: [unit()]));
      await tester.pumpAndSettle();
      // Once in the unit's tab and once in the pane's header.
      expect(find.text('24%'), findsWidgets);

      await change(tester, _status(ams: [unit(humidity: 25)]));
      // Both places that show it roll: the unit's tab and the pane's header.
      expect(
        rollingFigures(tester),
        unorderedEquals([('25%', '5'), ('25%', '5')]),
      );
    });

    testWidgets('turn red over a tint when a spool runs low', (tester) async {
      await pump(tester, _status(ams: [unit(remain: 21)]));
      await tester.pumpAndSettle();
      Color? ink(String text) => tester
          .widget<DashRollingText>(
            find.descendant(
              of: slots().first,
              matching: find.byWidgetPredicate(
                (w) => w is DashRollingText && w.data == text,
              ),
            ),
          )
          .style
          ?.color;
      final fine = ink('21%');

      statuses.put(_status(ams: [unit(remain: 19)]));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final mid = ink('19%');
      await tester.pumpAndSettle();
      final low = ink('19%');

      expect(low, isNot(fine));
      expect(mid, isNot(fine), reason: 'already on its way');
      expect(mid, isNot(low), reason: 'not there yet');
    });

    testWidgets('change at once where animations are off', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pump(tester, _status(ams: [unit()]));
      await tester.pumpAndSettle();

      statuses.put(_status(ams: [unit(humidity: 25, remain: 81)]));
      await tester.pump();

      expect(find.text('81%'), findsOneWidget);
      expect(find.text('25%'), findsWidgets);
      expect(rolling(tester), isFalse);
    });
  });
}
