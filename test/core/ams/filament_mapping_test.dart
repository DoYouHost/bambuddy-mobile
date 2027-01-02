import 'package:bambuddy_mobile/core/ams/filament_mapping.dart';
import 'package:bambuddy_mobile/core/models/external_slot.dart';
import 'package:bambuddy_mobile/core/models/filament_requirement.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

/// The port against the web itself: every case in the fixture was answered by
/// `useFilamentMapping.ts` (`tool/gen_filament_mapping_golden.sh`), from the
/// same printer and file JSON this test parses.
void main() {
  final cases = (readFixture('filament_mapping_golden.json') as List)
      .cast<Map<String, dynamic>>();

  test('every golden case maps as the web does', () {
    for (var n = 0; n < cases.length; n++) {
      final c = cases[n];
      final status = PrinterStatus.fromJson(
        c['status'] as Map<String, dynamic>,
      );
      final requirements = FilamentRequirement.parseList({
        'filaments': c['filaments'],
      });
      final loaded = buildLoadedFilaments(status);

      expect(
        [
          for (final l in loaded)
            {
              'global': l.globalTrayId,
              'color': l.color,
              'extruder': l.extruderId,
            },
        ],
        c['loaded'],
        reason: 'case $n: loaded slots',
      );

      final comparison = buildFilamentComparison(
        requirements,
        loaded,
        {
          for (final MapEntry(:key, :value)
              in (c['manual'] as Map<String, dynamic>).entries)
            int.parse(key): value as int,
        },
        preferLowest: effectivePreferLowest(
          c['setting'] as bool,
          status.amsFilamentBackup,
        ),
        inventoryByTrayId: {
          for (final MapEntry(:key, :value)
              in (c['inventory'] as Map<String, dynamic>).entries)
            int.parse(key): (value as num).toDouble(),
        },
        ftsActive: status.filaSwitch?.installed ?? false,
      );

      expect(buildAmsMapping(comparison), c['mapping'], reason: 'case $n');
      expect(
        [
          for (final x in comparison)
            switch (x.status) {
              FilamentMatch.match => 'match',
              FilamentMatch.typeOnly => 'type_only',
              FilamentMatch.mismatch => 'mismatch',
            },
        ],
        c['statuses'],
        reason: 'case $n: verdicts',
      );
    }
  });

  group('ciede2000', () {
    // Sharma, Wu & Dalal (2005), the reference pairs for the formula.
    test('reproduces the published reference pairs', () {
      expect(
        ciede2000([50, 2.6772, -79.7751], [50, 0, -82.7485]),
        closeTo(2.0425, 1e-4),
      );
      expect(
        ciede2000([50, 3.1571, -77.2803], [50, 0, -82.7485]),
        closeTo(2.8615, 1e-4),
      );
      expect(ciede2000([50, 2.5, 0], [50, 0, -2.5]), closeTo(4.3065, 1e-4));
      expect(
        ciede2000([60.2574, -34.0099, 36.2677], [60.4626, -34.1751, 39.4387]),
        closeTo(1.2644, 1e-4),
      );
    });
  });

  test('a mapping keeps the file\'s slot numbers', () {
    // A plate printing only slot 3 still sends [-1, -1, tray].
    const loaded = LoadedFilament(
      type: 'PLA',
      color: '#ff0000',
      amsId: 0,
      trayId: 1,
      isHt: false,
      isExternal: false,
      globalTrayId: 1,
    );
    final comparison = buildFilamentComparison(
      const [FilamentRequirement(slotId: 3, type: 'PLA', color: '#FF0000')],
      [loaded],
      const {},
    );
    expect(buildAmsMapping(comparison), [-1, -1, 1]);
    expect(buildAmsMapping(const []), isNull);
  });

  test('backup off overrides the setting; unknown keeps it', () {
    expect(effectivePreferLowest(true, false), isFalse);
    expect(effectivePreferLowest(true, null), isTrue);
    expect(effectivePreferLowest(false, true), isFalse);
  });

  group('mappingSlotLabel', () {
    LoadedFilament slot(int amsId, int trayId, {bool ht = false}) =>
        LoadedFilament(
          type: 'PLA',
          color: '#FFFFFF',
          amsId: amsId,
          trayId: trayId,
          isHt: ht,
          isExternal: false,
          globalTrayId: 0,
        );
    LoadedFilament input(int global) => LoadedFilament(
      type: 'PLA',
      color: '#FFFFFF',
      amsId: -1,
      trayId: 0,
      isHt: false,
      isExternal: true,
      globalTrayId: global,
    );
    PrinterStatus printer(List<int> inputs, {List<Object> ams = const []}) =>
        PrinterStatus.fromJson({
          'id': 1,
          'ams': ams,
          'vt_tray': [
            for (final id in inputs) {'id': id},
          ],
        });

    test('an AMS slot is lettered, the AMS 3H numbered', () {
      expect(mappingSlotLabel(slot(1, 2), null), 'B3');
      expect(mappingSlotLabel(slot(128, 0, ht: true), null), 'HT-A');
      expect(mappingSlotLabel(slot(32, 6), null), '3H-7');
    });

    test('one holder is left to the caller to name', () {
      expect(mappingSlotLabel(input(254), printer([254])), isNull);
      expect(mappingSlotLabel(input(254), null), isNull);
    });

    test('two holders are Ext-L and Ext-R', () {
      final dual = printer([254, 255]);
      expect(mappingSlotLabel(input(254), dual), 'Ext-L');
      expect(mappingSlotLabel(input(255), dual), 'Ext-R');
    });

    test('the name the user gave an input comes first, a single holder '
        'included', () {
      const names = ExternalSlotSettings({
        254: ExternalSlotSetting(name: 'Feeder'),
        255: ExternalSlotSetting(link: 'http://dryer.local/'),
      });
      final dual = printer([254, 255]);
      expect(mappingSlotLabel(input(254), dual, names: names), 'Feeder');
      // A link without a name leaves the label alone.
      expect(mappingSlotLabel(input(255), dual, names: names), 'Ext-R');
      expect(
        mappingSlotLabel(input(254), printer([254]), names: names),
        'Feeder',
      );
      final h3c = printer([for (var id = 247; id <= 255; id++) id]);
      expect(mappingSlotLabel(input(254), h3c, names: names), 'Feeder');
      expect(mappingSlotLabel(input(250), h3c, names: names), 'Ext-6');
      // An AMS slot is never renamed by an input's name.
      expect(mappingSlotLabel(slot(1, 2), null, names: names), 'B3');
    });

    test("a rack printer's inputs are named by hotend", () {
      final h3c = printer([for (var id = 247; id <= 255; id++) id]);
      expect(mappingSlotLabel(input(255), h3c), 'Ext-1');
      expect(mappingSlotLabel(input(254), h3c), 'Ext-2');
      expect(mappingSlotLabel(input(250), h3c), 'Ext-6');
    });
  });
}
