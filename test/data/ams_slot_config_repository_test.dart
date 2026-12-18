import 'package:bambuddy_mobile/core/ams/slot_configuration.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/ams_filament_preset.dart';
import 'package:bambuddy_mobile/data/ams_slot_config_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import '../helpers.dart';

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late AmsSlotConfigRepository repo;

  setUp(() {
    dio = testDio();
    adapter = mockServer(dio);
    repo = AmsSlotConfigRepository(dio);
  });

  group('preset sources', () {
    test('reads the filament tier out of the cloud settings', () {
      adapter.onGet(
        '/api/v1/cloud/settings',
        (s) => s.reply(200, {
          'filament': [
            {'setting_id': 'GFSL05_09', 'name': 'Bambu PLA Basic'},
            {'setting_id': 'PFUS123', 'name': 'My PLA', 'is_custom': true},
          ],
          'printer': [
            {'setting_id': 'GFSP01', 'name': 'X1C 0.4'},
          ],
        }),
      );

      expect(
        repo.cloudFilaments(),
        completion(
          isA<List<AmsFilamentPreset>>()
              .having((l) => l.map((p) => p.id), 'ids', [
                'GFSL05_09',
                'PFUS123',
              ])
              .having((l) => l.last.isUser, 'a user preset is marked', isTrue),
        ),
      );
    });

    test(
      'a missing cloud login surfaces as unauthorized, not as an empty list',
      () {
        // The picker has to tell "no presets" from "log in to see yours".
        adapter.onGet(
          '/api/v1/cloud/settings',
          (s) => s.reply(401, {'detail': 'Not authenticated'}),
        );

        expect(
          repo.cloudFilaments(),
          throwsA(
            isA<AuthException>().having(
              (e) => e.code,
              'code',
              AppErrorCode.unauthorized,
            ),
          ),
        );
      },
    );

    test('decodes an imported preset\'s compatibility list', () {
      adapter.onGet(
        '/api/v1/local-presets/',
        (s) => s.reply(200, {
          'filament': [
            {
              'id': 7,
              'name': 'eSUN PETG',
              'filament_type': 'PETG',
              'nozzle_temp_min': 230,
              'nozzle_temp_max': 250,
              'compatible_printers': '["Bambu Lab X1 Carbon 0.4 nozzle"]',
            },
          ],
        }),
      );

      expect(
        repo.localFilaments(),
        completion(
          isA<List<AmsFilamentPreset>>()
              .having((l) => l.single.pickerId, 'picker id', 'local_7')
              .having(
                (l) => l.single.compatiblePrinters,
                'compatible printers',
                ['Bambu Lab X1 Carbon 0.4 nozzle'],
              )
              .having((l) => l.single.nozzleTempMin, 'min temperature', 230),
        ),
      );
    });

    test('keeps an imported preset whose compatibility list is not JSON', () {
      // Unreadable evidence is not evidence — the preset stays offered.
      adapter.onGet(
        '/api/v1/local-presets/',
        (s) => s.reply(200, {
          'filament': [
            {'id': 7, 'name': 'eSUN PETG', 'compatible_printers': 'not json'},
          ],
        }),
      );

      expect(
        repo.localFilaments(),
        completion(
          isA<List<AmsFilamentPreset>>().having(
            (l) => l.single.compatiblePrinters,
            'compatible printers',
            isNull,
          ),
        ),
      );
    });

    test('reads the built-in table', () {
      adapter.onGet(
        '/api/v1/cloud/builtin-filaments',
        (s) => s.reply(200, [
          {'filament_id': 'GFL99', 'name': 'Generic PLA'},
        ]),
      );

      expect(
        repo.builtinFilaments(),
        completion(
          isA<List<AmsFilamentPreset>>().having(
            (l) => l.single.pickerId,
            'picker id',
            'builtin_GFL99',
          ),
        ),
      );
    });

    test('skips a preset the server sent without an id', () {
      // An entry with no id cannot be selected, and would crash the write.
      adapter.onGet(
        '/api/v1/cloud/builtin-filaments',
        (s) => s.reply(200, [
          {'name': 'Nameless'},
          {'filament_id': 'GFL99', 'name': 'Generic PLA'},
        ]),
      );

      expect(repo.builtinFilaments(), completion(hasLength(1)));
    });

    test('reads the printer-model registry', () {
      adapter.onGet(
        '/api/v1/slicer/printer-models',
        (s) => s.reply(200, {'Bambu Lab X1 Carbon': 'X1C'}),
      );

      expect(repo.printerModels(), completion({'Bambu Lab X1 Carbon': 'X1C'}));
    });
  });

  group('cloudFilamentId', () {
    test('answers the filament id from the preset detail', () {
      adapter.onGet(
        '/api/v1/cloud/settings/PFUS123',
        (s) => s.reply(200, {'filament_id': 'P285e239', 'base_id': 'GFL99'}),
      );

      expect(repo.cloudFilamentId('PFUS123'), completion('P285e239'));
    });

    test('answers null rather than failing when the detail cannot be read', () {
      // Best effort: losing the better id must not stop the slot being
      // configured with the one derived from the setting id.
      adapter.onGet(
        '/api/v1/cloud/settings/PFUS123',
        (s) => s.reply(500, {'detail': 'boom'}),
      );

      expect(repo.cloudFilamentId('PFUS123'), completion(isNull));
    });
  });

  group('slot presets', () {
    test('reads the mapping saved for a slot', () {
      adapter.onGet(
        '/api/v1/printers/1/slot-presets/0/2',
        (s) => s.reply(200, {
          'ams_id': 0,
          'tray_id': 2,
          'preset_id': 'GFSL05_09',
          'preset_name': 'Bambu PLA Basic',
        }),
      );

      expect(
        repo.slotPreset(1, amsId: 0, trayId: 2),
        completion(
          isA<SlotPreset>().having((p) => p.presetId, 'preset id', 'GFSL05_09'),
        ),
      );
    });

    test('an unmapped slot answers null, not an empty mapping', () {
      adapter.onGet(
        '/api/v1/printers/1/slot-presets/0/2',
        (s) => s.reply(200, null),
      );

      expect(repo.slotPreset(1, amsId: 0, trayId: 2), completion(isNull));
    });

    test('saves the mapping with the id the picker uses', () async {
      adapter.onPut(
        '/api/v1/printers/1/slot-presets/0/2',
        (s) => s.reply(200, {'ams_id': 0, 'tray_id': 2}),
        queryParameters: {
          'preset_id': 'local_7',
          'preset_name': 'eSUN PETG',
          'preset_source': 'local',
        },
      );

      await repo.saveSlotPreset(
        1,
        amsId: 0,
        trayId: 2,
        preset: const AmsFilamentPreset(
          source: AmsPresetSource.local,
          id: '7',
          name: 'eSUN PETG',
        ),
        presetName: 'eSUN PETG',
      );
    });

    test('saves the filament id the slot was configured with', () async {
      // Without it the server records none and cannot tell when the slot is
      // reconfigured elsewhere (#3216).
      adapter.onPut(
        '/api/v1/printers/1/slot-presets/0/2',
        (s) => s.reply(200, {'ams_id': 0, 'tray_id': 2}),
        queryParameters: {
          'preset_id': 'local_7',
          'preset_name': 'eSUN PETG',
          'preset_source': 'local',
          'tray_info_idx': 'P4d5e6f7',
        },
      );

      await repo.saveSlotPreset(
        1,
        amsId: 0,
        trayId: 2,
        preset: const AmsFilamentPreset(
          source: AmsPresetSource.local,
          id: '7',
          name: 'eSUN PETG',
        ),
        presetName: 'eSUN PETG',
        trayInfoIdx: 'P4d5e6f7',
      );
    });

    test('reads every slot of a printer by unit and tray, the external '
        'holder by its own ids', () async {
      // The server keys the external holder `255 * 4 + tray`, which is not the
      // firmware's 254/255; the entry's own ids are what count.
      adapter.onGet(
        '/api/v1/printers/1/slot-presets',
        (s) => s.reply(200, {
          '2': {
            'ams_id': 0,
            'tray_id': 2,
            'preset_id': 'local_7',
            'preset_name': 'eSUN PETG',
            'tray_info_idx': 'P4d5e6f7',
          },
          '1021': {
            'ams_id': 255,
            'tray_id': 1,
            'preset_id': 'GFSL99',
            'preset_name': 'Generic PLA',
            'tray_info_idx': null,
          },
        }),
      );

      final presets = await repo.slotPresets(1);

      expect(presets.keys, unorderedEquals([(0, 2), (255, 1)]));
      expect(presets[(0, 2)]!.trayInfoIdx, 'P4d5e6f7');
      expect(presets[(255, 1)]!.presetName, 'Generic PLA');
      expect(presets[(255, 1)]!.trayInfoIdx, isNull);
    });

    test('a printer with nothing saved lists nothing', () async {
      adapter.onGet(
        '/api/v1/printers/1/slot-presets',
        (s) => s.reply(200, <String, dynamic>{}),
      );

      expect(await repo.slotPresets(1), isEmpty);
    });

    for (final status in [403, 404, 500]) {
      test('a $status reads as no presets saved', () async {
        adapter.onGet(
          '/api/v1/printers/1/slot-presets',
          (s) => s.reply(status, {'detail': 'no'}),
        );

        expect(await repo.slotPresets(1), isEmpty);
      });
    }

    test('a lost session still ends the session', () async {
      adapter.onGet(
        '/api/v1/printers/1/slot-presets',
        (s) => s.reply(401, {'detail': 'Not authenticated'}),
      );

      await expectLater(repo.slotPresets(1), throwsA(isA<AuthException>()));
    });
  });

  group('the two commands', () {
    test('configure addresses the slot by its local ids', () async {
      // Not the global tray number `ams/load` takes — the server resolves the
      // external spool itself by adding 254.
      adapter.onPost(
        '/api/v1/printers/1/slots/255/1/configure',
        (s) => s.reply(200, {'success': true}),
        queryParameters: {
          'tray_info_idx': 'GFL99',
          'tray_type': 'PLA',
          'tray_sub_brands': 'Generic PLA',
          'tray_color': 'FFFFFFFF',
          'nozzle_temp_min': 190,
          'nozzle_temp_max': 230,
          'cali_idx': -1,
          'nozzle_diameter': '0.4',
          'setting_id': '',
          'kprofile_filament_id': '',
          'kprofile_setting_id': '',
          'k_value': 0,
        },
      );

      await repo.configureSlot(
        1,
        amsId: 255,
        trayId: 1,
        configuration: SlotConfiguration.forPreset(
          preset: const AmsFilamentPreset(
            source: AmsPresetSource.builtin,
            id: 'GFL99',
            name: 'Generic PLA',
          ),
          colourHex: 'FFFFFF',
          nozzleDiameter: '0.4',
        ),
      );
    });

    test(
      'answers the filament the slot was given, if the server says',
      () async {
        final configuration = SlotConfiguration.forPreset(
          preset: const AmsFilamentPreset(
            source: AmsPresetSource.builtin,
            id: 'GFL99',
            name: 'Generic PLA',
          ),
          colourHex: 'FFFFFF',
          nozzleDiameter: '0.4',
        );
        Future<String?> answered(Object body) {
          adapter.onPost(
            '/api/v1/printers/1/slots/0/0/configure',
            (s) => s.reply(200, body),
            queryParameters: configuration.toQuery(),
          );
          return repo.configureSlot(
            1,
            amsId: 0,
            trayId: 0,
            configuration: configuration,
          );
        }

        expect(await answered({'tray_info_idx': 'P4d64437'}), 'P4d64437');
        expect(await answered({'success': true}), isNull);
        expect(await answered('OK'), isNull);
      },
    );

    test('reset posts to the tray route', () async {
      adapter.onPost(
        '/api/v1/printers/1/ams/0/tray/3/reset',
        (s) => s.reply(200, {'success': true}),
      );

      await repo.resetSlot(1, amsId: 0, trayId: 3);
    });

    test('a printer that is not connected surfaces its 400', () {
      // The route answers 400 for a disconnected printer; the sheet says so
      // rather than reporting success.
      adapter.onPost(
        '/api/v1/printers/1/ams/0/tray/3/reset',
        (s) => s.reply(400, {'detail': 'Printer not connected'}),
      );

      expect(
        repo.resetSlot(1, amsId: 0, trayId: 3),
        throwsA(isA<ApiException>()),
      );
    });

    test('a key without printers:control is refused', () {
      adapter.onPost(
        '/api/v1/printers/1/ams/0/tray/3/reset',
        (s) => s.reply(403, {'detail': 'forbidden'}),
      );

      expect(
        repo.resetSlot(1, amsId: 0, trayId: 3),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AppErrorCode.forbidden,
          ),
        ),
      );
    });
  });

  group('K profiles', () {
    test('reads the printer table for one nozzle size', () async {
      // The diameter is a filter, not a hint: a 0.4 calibration means nothing
      // on a 0.6 nozzle.
      adapter.onGet(
        '/api/v1/printers/1/kprofiles/',
        (s) => s.reply(200, {
          'nozzle_diameter': '0.6',
          'profiles': [
            {
              'slot_id': 3,
              'name': 'PLA basic',
              'k_value': '0.020000',
              'filament_id': 'GFL05',
              'extruder_id': 1,
              'setting_id': 'PFUS123',
            },
            'not an object',
          ],
        }),
        queryParameters: {'nozzle_diameter': '0.6'},
      );

      final profiles = await repo.kProfiles(1, nozzleDiameter: '0.6');

      expect(profiles, hasLength(1), reason: 'a junk row drops, the rest stay');
      expect(profiles.single.slotId, 3);
      expect(profiles.single.k, 0.02);
      expect(
        profiles.single.kValue,
        '0.020000',
        reason: 'kept verbatim — it is half the identity key',
      );
      expect(profiles.single.optionId, '1|PLA basic|0.020000|GFL05||');
    });

    test('a printer that is not connected surfaces its 400', () {
      // Left to the caller: the sheet drops the picker rather than failing.
      adapter.onGet(
        '/api/v1/printers/1/kprofiles/',
        (s) => s.reply(400, {'detail': 'Printer not connected'}),
        queryParameters: {'nozzle_diameter': '0.4'},
      );

      expect(
        repo.kProfiles(1, nozzleDiameter: '0.4'),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('filamentNames', () {
    test('asks once for the sorted, de-duplicated ids and keeps the names', () {
      // The body is matched exactly: an unsorted or repeated list is no match.
      adapter.onPost(
        '/api/v1/cloud/filament-info',
        (s) => s.reply(200, {
          'GFA00': {'name': ' Bambu PLA Basic ', 'k': null},
          'GFG02': {'name': 'Bambu PETG HF', 'k': 0.02},
        }),
        data: ['GFA00', 'GFG02'],
        // A list body is not sent as JSON unless it says so, and the server
        // answers 422 to text.
        headers: {Headers.contentTypeHeader: Headers.jsonContentType},
      );

      expect(
        repo.filamentNames(['GFG02', '', 'GFA00', 'GFG02']),
        completion({'GFA00': 'Bambu PLA Basic', 'GFG02': 'Bambu PETG HF'}),
      );
    });

    test('leaves out an id nothing resolved and a malformed entry', () {
      // The server answers every id it was asked about, with an empty name
      // for the ones it could not name.
      adapter.onPost(
        '/api/v1/cloud/filament-info',
        (s) => s.reply(200, {
          'GFA00': {'name': 'Bambu PLA Basic', 'k': null},
          'GFX99': {'name': '', 'k': null},
          'GFX98': {'name': '   '},
          'GFX97': {'k': 0.02},
          'GFX96': 'Bambu ABS',
          'GFX95': {'name': 7},
        }),
        data: ['GFA00', 'GFX95', 'GFX96', 'GFX97', 'GFX98', 'GFX99'],
      );

      expect(
        repo.filamentNames([
          'GFA00',
          'GFX99',
          'GFX98',
          'GFX97',
          'GFX96',
          'GFX95',
        ]),
        completion({'GFA00': 'Bambu PLA Basic'}),
      );
    });

    test('cuts the printer a profile name was made for', () {
      adapter.onPost(
        '/api/v1/cloud/filament-info',
        (s) => s.reply(200, {
          'GFA00': {'name': 'Bambu PLA Basic @BBL X1C'},
          'GFG02': {'name': 'Bambu PETG HF @BBL A1M 0.2 nozzle'},
          // Only the last "@" starts the printer; an earlier one is the name's.
          'GFX01': {'name': 'eSun PLA+ @220C @BBL X1C'},
          'GFX02': {'name': '#'},
        }),
        data: ['GFA00', 'GFG02', 'GFX01', 'GFX02'],
      );

      expect(
        repo.filamentNames(['GFA00', 'GFG02', 'GFX01', 'GFX02']),
        completion({
          'GFA00': 'Bambu PLA Basic',
          'GFG02': 'Bambu PETG HF',
          'GFX01': 'eSun PLA+ @220C',
          // GFX02 is a clone prefix and nothing else, so it names nothing.
        }),
      );
    });

    test('asks for nothing and names nothing without an id', () async {
      var requests = 0;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests++;
            handler.next(options);
          },
        ),
      );

      expect(await repo.filamentNames(const ['', '']), isEmpty);
      expect(requests, 0);
    });

    for (final status in [401, 403, 404, 500]) {
      test('a $status is no names, not an error', () {
        // 401 is an API key from before per-user ownership, 403 one without the
        // cloud scope, 404 a server without the route.
        adapter.onPost(
          '/api/v1/cloud/filament-info',
          (s) => s.reply(status, {'detail': 'no'}),
          data: ['GFA00'],
        );

        expect(repo.filamentNames(['GFA00']), completion(isEmpty));
      });
    }

    test('a reply that is not an object is no names', () {
      adapter.onPost(
        '/api/v1/cloud/filament-info',
        (s) => s.reply(200, ['GFA00']),
        data: ['GFA00'],
      );

      expect(repo.filamentNames(['GFA00']), completion(isEmpty));
    });
  });
}
