import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_providers.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

/// The calibrations in a spool's details: on a hotend rack each one says which
/// nozzle it was measured on (server #3828).
void main() {
  test('nozzle_pos is read, and absent or odd is none', () {
    int? pos(Map<String, dynamic> extra) =>
        SpoolKProfile.fromJson({'id': 1, ...extra}).nozzlePos;

    expect(pos({'nozzle_pos': 19}), 19);
    expect(pos({}), isNull);
    expect(pos({'nozzle_pos': 'x'}), isNull);
  });

  for (final scale in testTextScales) {
    testWidgets('a rack calibration names its nozzle, at $scale', (
      tester,
    ) async {
      const spool = Spool(
        id: 1,
        material: 'PLA',
        brand: 'Alpha',
        kProfiles: [
          SpoolKProfile(
            id: 1,
            name: 'Rack',
            kValue: 0.022,
            nozzleDiameter: '0.6',
            nozzlePos: 19,
          ),
          // An older server, a toolhead nozzle: nothing to name.
          SpoolKProfile(
            id: 2,
            name: 'Plain',
            kValue: 0.02,
            nozzleDiameter: '0.4',
          ),
        ],
      );
      await pumpPhone(
        tester,
        const InventoryScreen(),
        builder: textScaled(scale),
        overrides: [
          inertGroupSpoolsOverride,
          inventoryProvider.overrideWith(
            () => FixedInventory(InventoryState(spools: [spool])),
          ),
          noServerProfileOverride,
        ],
      );
      await settle(tester);
      await tester.tap(find.textContaining('Alpha').first);
      await settle(tester);

      final rack =
          '${pl.inventoryKProfileLine('0.6', '0.022')} · '
          '${pl.tempNozzleNumbered('4')}';
      await tester.scrollUntilVisible(
        find.text(rack),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text(rack), findsOneWidget);
      expect(
        find.text(pl.inventoryKProfileLine('0.4', '0.020')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
