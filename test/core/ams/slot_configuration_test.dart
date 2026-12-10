import 'package:bambuddy_mobile/core/ams/slot_configuration.dart';
import 'package:bambuddy_mobile/core/models/ams_filament_preset.dart';
import 'package:bambuddy_mobile/core/models/k_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a Bambu cloud preset sends its own setting id and filament id', () {
    final config = SlotConfiguration.forPreset(
      preset: AmsFilamentPreset(
        source: AmsPresetSource.cloud,
        id: 'GFSL05_09',
        name: 'Bambu PLA Basic @BBL X1C',
      ),
      colourHex: 'FF0000',
      nozzleDiameter: '0.4',
    );

    expect(config.trayInfoIdx, 'GFL05');
    expect(config.settingId, 'GFSL05_09');
    expect(config.trayType, 'PLA');
    expect(config.traySubBrands, 'Bambu PLA Basic');
    expect(config.nozzleTempMin, 190);
    expect(config.nozzleTempMax, 230);
  });

  test('a user cloud preset prefers the filament id read from its detail', () {
    // Deriving the id from the setting id would resolve the slot to the
    // generic the preset inherits from (bambuddy #1053).
    final config = SlotConfiguration.forPreset(
      preset: AmsFilamentPreset(
        source: AmsPresetSource.cloud,
        id: 'PFUS9ac902733670a9',
        name: 'Devil Design PETG @Bambu Lab X1 Carbon 0.4 nozzle',
        isUser: true,
      ),
      colourHex: '00FF00',
      nozzleDiameter: '0.4',
      cloudFilamentId: 'P285e239',
    );

    expect(config.trayInfoIdx, 'P285e239');
    expect(config.settingId, 'PFUS9ac902733670a9');
    expect(config.traySubBrands, 'Devil Design PETG');
  });

  test(
    'a built-in entry is already the filament id, and carries no setting',
    () {
      // Sending a setting id the printer cannot look up leaves the slot half
      // configured.
      final config = SlotConfiguration.forPreset(
        preset: AmsFilamentPreset(
          source: AmsPresetSource.builtin,
          id: 'GFG99',
          name: 'Generic PETG',
        ),
        colourHex: '112233',
        nozzleDiameter: '0.6',
      );

      expect(config.trayInfoIdx, 'GFG99');
      expect(config.settingId, '');
      expect(config.trayType, 'PETG');
      expect(config.nozzleTempMin, 220);
      expect(config.nozzleTempMax, 260);
    },
  );

  test('an imported preset falls back to the closest Bambu generic', () {
    final config = SlotConfiguration.forPreset(
      preset: AmsFilamentPreset(
        source: AmsPresetSource.local,
        id: '7',
        name: 'eSUN ABS+ @Bambu Lab X1 Carbon 0.4 nozzle',
        filamentType: 'ABS',
      ),
      colourHex: 'FFFFFF',
      nozzleDiameter: '0.4',
    );

    expect(config.trayInfoIdx, 'GFB99');
    expect(config.settingId, '');
    expect(config.trayType, 'ABS');
  });

  test('an imported preset keeps the temperatures its bundle recorded', () {
    final config = SlotConfiguration.forPreset(
      preset: AmsFilamentPreset(
        source: AmsPresetSource.local,
        id: '7',
        name: 'eSUN PLA Pro',
        filamentType: 'PLA',
        nozzleTempMin: 205,
        nozzleTempMax: 225,
      ),
      colourHex: 'FFFFFF',
      nozzleDiameter: '0.4',
    );

    expect(config.nozzleTempMin, 205);
    expect(config.nozzleTempMax, 225);
  });

  test(
    'a half-recorded range fills its gap from the material, not from PLA',
    () {
      final config = SlotConfiguration.forPreset(
        preset: AmsFilamentPreset(
          source: AmsPresetSource.local,
          id: '7',
          name: 'eSUN PETG',
          filamentType: 'PETG',
          nozzleTempMin: 235,
        ),
        colourHex: 'FFFFFF',
        nozzleDiameter: '0.4',
      );

      expect(config.nozzleTempMin, 235);
      expect(config.nozzleTempMax, 260);
    },
  );

  test('reads the material from the name, over the type the bundle stored', () {
    // Older importers record "PLA Support for PETG" as PLA; the printer would
    // then get a range 40 °C too cold.
    final config = SlotConfiguration.forPreset(
      preset: AmsFilamentPreset(
        source: AmsPresetSource.local,
        id: '7',
        name: 'PLA Support for PETG',
        filamentType: 'PLA',
      ),
      colourHex: 'FFFFFF',
      nozzleDiameter: '0.4',
    );

    expect(config.trayType, 'PETG');
    expect(config.nozzleTempMax, 260);
  });

  test('makes the colour opaque, and leaves the hash off', () {
    // The server answers 422 for a `#`, and a transparent alpha is how an
    // empty slot is reported.
    final config = SlotConfiguration.forPreset(
      preset: AmsFilamentPreset(
        source: AmsPresetSource.builtin,
        id: 'GFL99',
        name: 'Generic PLA',
      ),
      colourHex: 'A1B2C3',
      nozzleDiameter: '0.4',
    );

    expect(config.trayColour, 'A1B2C3FF');
  });

  test('sends every parameter the route declares', () {
    // All 12 are required or defaulted server-side; a missing one is a 422.
    final query = SlotConfiguration.forPreset(
      preset: AmsFilamentPreset(
        source: AmsPresetSource.builtin,
        id: 'GFL99',
        name: 'Generic PLA',
      ),
      colourHex: 'FFFFFF',
      nozzleDiameter: '0.4',
    ).toQuery();

    expect(
      query.keys,
      containsAll(<String>[
        'tray_info_idx',
        'tray_type',
        'tray_sub_brands',
        'tray_color',
        'nozzle_temp_min',
        'nozzle_temp_max',
        'cali_idx',
        'nozzle_diameter',
        'setting_id',
        'kprofile_filament_id',
        'kprofile_setting_id',
        'k_value',
      ]),
    );
    // No K profile picked yet — the printer keeps its default K = 0.020.
    expect(query['cali_idx'], -1);
    expect(query['k_value'], 0);
  });

  group('the K profile', () {
    final preset = const AmsFilamentPreset(
      source: AmsPresetSource.builtin,
      id: 'GFL99',
      name: 'Generic PLA',
    );

    test('travels with its own filament context, not the preset\'s', () {
      // The printer drops a cali_idx that belongs to a different filament id,
      // so the server realigns the slot to the profile's own before selecting
      // it — which it can only do if both ids travel.
      final query = SlotConfiguration.forPreset(
        preset: preset,
        colourHex: 'FFFFFF',
        nozzleDiameter: '0.4',
        kProfile: const KProfile(
          slotId: 4,
          name: 'PLA basic',
          kValue: '0.035000',
          filamentId: 'GFL05',
          settingId: 'PFUS123',
        ),
      ).toQuery();

      expect(query['cali_idx'], 4);
      expect(query['kprofile_filament_id'], 'GFL05');
      expect(query['kprofile_setting_id'], 'PFUS123');
      expect(query['k_value'], 0.035);
    });

    test('a calibration nobody was offered is kept, not wiped', () {
      // The route always sends extrusion_cali_sel, so -1 is not "leave it
      // alone" — it resets the printer to K = 0.020. Writing that because the
      // table failed to load costs the user a recalibration.
      final query = SlotConfiguration.forPreset(
        preset: preset,
        colourHex: 'FFFFFF',
        nozzleDiameter: '0.4',
        keepCaliIdx: 7,
        keepK: 0.03,
      ).toQuery();

      expect(query['cali_idx'], 7);
    });

    test('a profile that was picked outranks what the slot had', () {
      final query = SlotConfiguration.forPreset(
        preset: preset,
        colourHex: 'FFFFFF',
        nozzleDiameter: '0.4',
        kProfile: const KProfile(slotId: 4, name: 'x', kValue: '0.030000'),
        keepCaliIdx: 7,
      ).toQuery();

      expect(query['cali_idx'], 4);
    });

    test('slot 0 is the printer default, not a profile to select', () {
      // The schema uses slot_id 0 for a profile that was never stored, so
      // selecting it would name the default and mean nothing. Its value still
      // travels — the server applies it directly when nothing is selected.
      final query = SlotConfiguration.forPreset(
        preset: preset,
        colourHex: 'FFFFFF',
        nozzleDiameter: '0.4',
        kProfile: const KProfile(slotId: 0, name: 'fresh', kValue: '0.041000'),
      ).toQuery();

      expect(query['cali_idx'], -1);
      expect(query['k_value'], 0.041);
    });

    test('none picked leaves the printer on its default', () {
      final query = SlotConfiguration.forPreset(
        preset: preset,
        colourHex: 'FFFFFF',
        nozzleDiameter: '0.4',
      ).toQuery();

      expect(query['cali_idx'], -1);
      expect(query['kprofile_filament_id'], '');
      expect(query['kprofile_setting_id'], '');
      expect(query['k_value'], 0);
    });
  });

  group('the calibration kept from the slot', () {
    SlotConfiguration written({
      AmsFilamentPreset? preset,
      String? slotFilamentId,
      String? cloudFilamentId,
    }) => SlotConfiguration.forPreset(
      preset:
          preset ??
          const AmsFilamentPreset(
            source: AmsPresetSource.builtin,
            id: 'GFL99',
            name: 'Generic PLA',
          ),
      colourHex: 'FFFFFF',
      nozzleDiameter: '0.4',
      keepCaliIdx: 4,
      keepK: 0.02,
      slotFilamentId: slotFilamentId,
      cloudFilamentId: cloudFilamentId,
    );

    test('stays with the same filament, or an unreported one', () {
      expect(written(slotFilamentId: 'GFL99').caliIdx, 4);
      expect(written(slotFilamentId: '').caliIdx, 4);
      expect(written().caliIdx, 4);
    });

    test('goes when its value is unknown', () {
      for (final k in [null, 0.0]) {
        final config = SlotConfiguration.forPreset(
          preset: const AmsFilamentPreset(
            source: AmsPresetSource.builtin,
            id: 'GFL99',
            name: 'Generic PLA',
          ),
          colourHex: 'FFFFFF',
          nozzleDiameter: '0.4',
          keepCaliIdx: 4,
          keepK: k,
          slotFilamentId: 'GFL99',
        );

        expect(config.caliIdx, -1, reason: '$k');
        expect(config.kValue, 0, reason: '$k');
        expect(config.toQuery(), isNot(contains('clear_k_profile')));
      }
    });

    test('its value travels only with a kept index', () {
      SlotConfiguration kept({int? index, bool clear = false}) =>
          SlotConfiguration.forPreset(
            preset: const AmsFilamentPreset(
              source: AmsPresetSource.builtin,
              id: 'GFL99',
              name: 'Generic PLA',
            ),
            colourHex: 'FFFFFF',
            nozzleDiameter: '0.4',
            keepCaliIdx: index,
            keepK: 0.03,
            clearKProfile: clear,
          );

      expect(kept(index: 4).kValue, 0.03);
      // On -1 a value would be written to the printer as a manual K.
      expect(kept().kValue, 0);
      expect(kept(index: 0).kValue, 0);
      expect(kept(index: -1).kValue, 0);
      // The flag means nothing beside a selected profile.
      expect(
        kept(index: 4, clear: true).toQuery(),
        isNot(contains('clear_k_profile')),
      );
      expect(
        kept(clear: true).toQuery(),
        containsPair('clear_k_profile', true),
      );
    });

    test('goes with another filament', () {
      expect(written(slotFilamentId: 'GFG99').caliIdx, -1);
    });

    test('a user cloud preset is judged by the id it writes', () {
      const own = AmsFilamentPreset(
        source: AmsPresetSource.cloud,
        id: 'PFUS9ac902733670a9_02',
        name: 'My PLA',
      );

      expect(
        written(
          preset: own,
          slotFilamentId: 'P285e239',
          cloudFilamentId: 'P285e239',
        ).caliIdx,
        4,
      );
    });

    test('a cloud preset brings its own filament id from the list', () {
      AmsFilamentPreset listed(String settingId) =>
          AmsFilamentPreset.fromCloudJson({
            'setting_id': settingId,
            'name': 'x',
            'filament_id': 'P285e239',
          });

      expect(listed('PFUS9ac902733670a9_02').filamentId, 'P285e239');
      expect(listed('GFSNLS03_04').filamentId, 'P285e239');
      // A bare official id names two filaments; the rule reads it.
      expect(listed('GFSA05').filamentId, isNull);
      expect(
        AmsFilamentPreset.fromCloudJson({'setting_id': 'a'}).filamentId,
        isNull,
      );
      expect(
        written(preset: listed('PFUS1_02'), slotFilamentId: 'P285e239').caliIdx,
        4,
      );
    });
  });
}
