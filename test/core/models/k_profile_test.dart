import 'package:bambuddy_mobile/core/models/k_profile.dart';
import 'package:bambuddy_mobile/core/printers/nozzle_rack.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('KProfile', () {
    test('fromJson parses full profile correctly', () {
      final json = {
        'slot_id': 3,
        'name': 'Bambu PLA Basic 0.4',
        'k_value': '0.020000',
        'extruder_id': 1,
        'nozzle_diameter': '0.4',
        'filament_id': 'GFL99',
        'setting_id': 'set-123',
      };

      final profile = KProfile.fromJson(json);

      expect(profile.slotId, 3);
      expect(profile.name, 'Bambu PLA Basic 0.4');
      expect(profile.kValue, '0.020000');
      expect(profile.extruderId, 1);
      expect(profile.nozzleDiameter, '0.4');
      expect(profile.filamentId, 'GFL99');
      expect(profile.settingId, 'set-123');
      expect(profile.k, closeTo(0.02, 0.0001));
      expect(profile.optionId, '1|Bambu PLA Basic 0.4|0.020000|GFL99||');
    });

    test('fromJson handles defaults for missing/null values', () {
      final json = <String, dynamic>{};

      final profile = KProfile.fromJson(json);

      expect(profile.slotId, 0);
      expect(profile.name, '');
      expect(profile.kValue, '0');
      expect(profile.extruderId, 0);
      expect(profile.nozzleDiameter, '');
      expect(profile.filamentId, '');
      expect(profile.settingId, isNull);
      expect(profile.k, 0.0);
      expect(profile.optionId, '0||0|||');
    });

    test(
      'optionId distinguishes profiles with different filamentId but same name and k',
      () {
        const p1 = KProfile(
          slotId: 1,
          name: 'Generic PETG',
          kValue: '0.035000',
          filamentId: 'GFB00',
        );
        const p2 = KProfile(
          slotId: 2,
          name: 'Generic PETG',
          kValue: '0.035000',
          filamentId: 'GFB01',
        );

        expect(p1.optionId, isNot(equals(p2.optionId)));
      },
    );

    test('optionId keeps each extruder\'s calibration apart', () {
      const pExtruder0 = KProfile(
        slotId: 1,
        extruderId: 0,
        name: 'Bambu PLA Basic',
        kValue: '0.020000',
        filamentId: 'GFL99',
      );
      const pExtruder1 = KProfile(
        slotId: 5,
        extruderId: 1,
        name: 'Bambu PLA Basic',
        kValue: '0.020000',
        filamentId: 'GFL99',
      );

      expect(pExtruder0.optionId, isNot(equals(pExtruder1.optionId)));
    });
  });

  group('the nozzle it was measured on', () {
    KProfile parse(Map<String, dynamic> extra) =>
        KProfile.fromJson({'slot_id': 1, 'name': 'PLA', ...extra});

    test('reads the flow and the rack hotend', () {
      final p = parse({'nozzle_id': 'HH00-0.4', 'nozzle_pos': 19});

      expect(p.flow, NozzleFlow.highFlow);
      expect(p.hotendNumber, 4);
    });

    test('an older server and an X1C send neither', () {
      final p = parse({'nozzle_id': ''});

      expect(p.flow, isNull);
      expect(p.nozzlePos, isNull);
      expect(p.hotendNumber, isNull);
    });

    test('a toolhead position or nonsense is no rack hotend', () {
      for (final pos in [0, 1, 15, -1, 'x']) {
        expect(parse({'nozzle_pos': pos}).hotendNumber, isNull, reason: '$pos');
      }
      expect(parse({'nozzle_pos': '16'}).hotendNumber, 1);
    });

    test('every flow code, and what only looks like one', () {
      expect(nozzleFlowOf('HS00-0.4'), NozzleFlow.standard);
      expect(nozzleFlowOf(' hh01 '), NozzleFlow.highFlow);
      expect(nozzleFlowOf('HU00'), NozzleFlow.tpuHighFlow);
      expect(nozzleFlowOf('HT01'), NozzleFlow.tpu285);
      expect(nozzleFlowOf('HB00-0.6'), NozzleFlow.e3dHighFlow);
      expect(nozzleFlowOf('HT'), NozzleFlow.tpu285);
      // The web's rule: HH and HS on two letters, the rest as a whole code.
      expect(nozzleFlowOf('HSX'), NozzleFlow.standard);
      for (final raw in ['hardened_steel', 'HE01', 'HTX', 'HT1', '', null]) {
        expect(nozzleFlowOf(raw), isNull, reason: '$raw');
      }
    });
  });
}
