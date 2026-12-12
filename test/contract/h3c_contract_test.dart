import 'dart:convert';

import 'package:bambuddy_mobile/core/ams/filament_mapping.dart';
import 'package:bambuddy_mobile/core/ams/k_profile_match.dart';
import 'package:bambuddy_mobile/core/ams/slot_addressing.dart';
import 'package:bambuddy_mobile/core/ams/slot_configuration.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/core/models/ams_filament_preset.dart';
import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/core/models/k_profile.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/printers/nozzle_rack.dart';
import 'package:bambuddy_mobile/data/ams_slot_config_repository.dart';
import 'package:bambuddy_mobile/data/inventory_source.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// The H3C (server #3442) as the app reads it: its AMS 3H as unit 32, slots
/// numbered 28-36, the dryer's own slots and readings, and the rack with the
/// mounted nozzle's home (`addr_id`).
///
/// The report is the live capture from the server's `test_h3c_ams3h.py`
/// (`FRAME`, firmware 01.01.03.00, mid-print, tray_now "6", slot 7 empty) with
/// its drying zones (`TestDrying.ZONES`). The capture has no `vt_tray`, so the
/// nine external inputs are left to the unit tests rather than invented here.
///
/// A printer of its own, deleted afterwards: the seeded X1C stays as the other
/// files expect it.
void main() {
  group('H3C', skip: brokerSkipReason, () {
    const serial = '00M09A000000032';

    Map<String, Object?> tray(int id, String colour) => {
      'id': '$id',
      'state': 27,
      'tray_type': 'PLA',
      'tray_color': colour,
      'remain': -1,
      'tray_info_idx': 'GFL99',
      'tag_uid': '0000000000000000',
    };

    // The capture's nine hotends: slot 6's on the toolhead (id 0, addr_id 6),
    // 23 an empty high-temperature one.
    //
    // `p_t` is the nozzle's accumulated print time in seconds (#1908), which
    // the capture's firmware sends for all but the empty one.
    Map<String, Object?> hotend(int id, int addr, String colour) => {
      'id': id,
      'addr_id': addr,
      'type': id == 23 ? 'HT01' : 'HS01',
      'diameter': 0.4,
      'color_m': colour,
      'fila_id': colour == '00000000' ? '' : 'GFL99',
      'wear': id + 1,
      if (id != 23) 'p_t': 3600 * (addr + 1) + 61,
      'stat': addr == 6 ? 1 : 0,
      'tm': 300,
      'sn': 'SN-$id',
    };

    final report = <String, Object?>{
      'command': 'push_status',
      'device': {
        'nozzle': {
          'info': [
            hotend(16, 0, 'DE4343FF'),
            hotend(17, 1, 'FFFFFFFF'),
            hotend(18, 2, '757575FF'),
            hotend(19, 3, '000000FF'),
            hotend(20, 4, '0178BFFF'),
            hotend(21, 5, 'AE96D4FF'),
            hotend(0, 6, 'F7D959FF'),
            hotend(23, 7, '00000000'),
            hotend(24, 8, '61C680FF'),
          ],
        },
      },
      'ams': {
        'tray_now': '6',
        'tray_pre': '6',
        'tray_tar': '6',
        'tray_exist_bits': '17f0000000',
        'ams_exist_bits': '2000',
        'ams': [
          {
            'id': '32',
            'info': '240842026',
            'dry_info': '1',
            'tray': [
              tray(0, 'DE4343FF'),
              tray(1, 'FFFFFFFF'),
              tray(2, '757575FF'),
              tray(3, '000000FF'),
              tray(4, '0178BFFF'),
              tray(5, 'AE96D4FF'),
              tray(6, 'F7D959FF'),
              {'id': '7', 'state': 160},
              tray(8, '61C680FF'),
            ],
            'zone_info': [
              {
                'zone_id': 0,
                'zone_slots': [5, 7],
                'dry_time': 675,
                'info': '240842026',
                'temp': '55.5',
                'humidity_raw': '25',
              },
              {
                'zone_id': 1,
                'zone_slots': [0, 1, 2, 3, 4, 6, 8],
                'dry_time': 675,
                'info': '240042006',
                'temp': '27.6',
                'humidity_raw': '33',
              },
            ],
          },
        ],
      },
    };

    late Dio dio;
    late int printerId;
    late PrinterStatus status;
    // Whether the server knows the H3C (#3442): it then types the unit.
    late bool knowsH3c;

    setUpAll(() async {
      dio = await authenticatedDio();
      printerId = await createBrokerPrinter(
        dio,
        name: 'Contract H3C',
        serial: serial,
        model: 'H3C',
      );
      status = await reportUntil(
        dio,
        printerId: printerId,
        serial: serial,
        report: report,
        what: 'the AMS 3H',
        ready: (s) =>
            s.ams?.where((u) => u.id == 32).firstOrNull?.trays?.length == 9,
      );

      final raw = (await dio.get<Map<String, dynamic>>(
        '/api/v1/printers/$printerId/status',
      )).data!;
      knowsH3c = (raw['ams'] as List)
          .cast<Map<String, dynamic>>()
          .single
          .containsKey('ams_type');
    });

    tearDownAll(() => dio.delete<void>('/api/v1/printers/$printerId'));

    test('each nozzle\'s own figures reach the app, the print time where '
        'the server has it', () async {
      final rack = status.nozzleRack!;
      final seventeen = rack.singleWhere((n) => n.id == 17);

      expect(seventeen.wear, 18);
      expect(seventeen.maxTemp, 300);
      expect(seventeen.serialNumber, 'SN-17');
      expect(rack.singleWhere((n) => n.id == 0).stat, 1);

      final raw = (await dio.get<Map<String, dynamic>>(
        '/api/v1/printers/$printerId/status',
      )).data!;
      final servesPrintTime = (raw['nozzle_rack'] as List).cast<Map>().every(
        (n) => n.containsKey('print_time_s'),
      );
      if (!servesPrintTime) {
        // A server before #1908: the key is absent, so the nozzle reports none.
        expect(seventeen.printTimeS, isNull);
        markTestSkipped('server predates nozzle print time (#1908)');
        return;
      }
      // addr_id 1 reports 3600 * 2 + 61; the empty hotend reports none.
      expect(seventeen.printTimeS, 7261);
      expect(rack.singleWhere((n) => n.id == 23).printTimeS, isNull);
    });

    test('the AMS 3H reaches the app numbered as on the web', () {
      final unit = status.ams!.singleWhere((u) => u.id == 32);

      // Unit 32 is the AMS 3H by its id alone, so the name and numbering hold
      // on any server.
      expect(amsUnitName(unit.id!, amsType: unit.amsType), 'AMS 3H');
      expect(status.trayLayout.rack, isTrue);

      if (!knowsH3c) {
        // A server older than the H3C: no type, no dryer, its own tray_now.
        // The app still reads the status, and shows no dryer.
        expect(unit.hasDryer, isFalse);
        markTestSkipped('server predates the H3C (#3442)');
        return;
      }

      expect(unit.amsType, AmsType.zmultiA);
      expect(unit.canDry, isTrue);
      // The ambient zone is the unit's reading, the drying zone the dryer's.
      expect((unit.humidity, unit.temp), (33, 27.6));
      // Printbuddy names the drying zone `dry_zone_slots` and sends no humidity
      // or temperature for it (measured 2026-12-11).
      expect(unit.dryerSlots, [5, 7]);
      if (contractFlavor != 'printbuddy') {
        expect((unit.dryerHumidity, unit.dryerTemp), (25, 55.5));
      }

      // tray_now "6" is the raw slot; the server hands out global 34.
      expect(status.trayNow, 34);
      expect(status.activeTray?.trayColor, 'F7D959FF');
      expect(
        [for (final f in buildLoadedFilaments(status)) f.globalTrayId],
        [28, 29, 30, 31, 32, 33, 34, 36],
        reason: 'slot 7 (35) is empty',
      );

      // The rack card: nine positions, the toolhead's nozzle at its home 7.
      final rack = rackCardPositions(status.nozzleRack, rackPrinter: true)!;
      expect(rack, hasLength(maxRackSlotCount));
      // Printbuddy copies all nine hotends into `nozzle_rack` but drops `addr_id`
      // (`NozzleRackSlot`), so the one on the carriage has no home position and is
      // not placed: eight docked, none mounted (measured 2026-12-11).
      if (contractFlavor == 'printbuddy') {
        expect(rack.where((p) => p.mounted), isEmpty);
        expect(rack.where((p) => p.slot == null), hasLength(1));
        return;
      }
      expect(
        [
          for (final p in rack)
            if (p.mounted) p.position,
        ],
        [7],
      );
      expect(rack[6].slot?.filamentColor, 'F7D959FF');
      expect(rack.where((p) => p.slot == null), isEmpty);
    });

    test(
      "a spool assigned to a rack input reads back under it, as Ext-n",
      () async {
        final source = NativeInventorySource(dio);
        final spool = await source.createSpool(
          SpoolDraft(
            material: 'PETG',
            brand: 'H3C ${DateTime.now().millisecondsSinceEpoch}',
            labelWeight: 1000,
          ),
        );
        final quiet = Options(validateStatus: (_) => true);
        addTearDown(() async {
          await dio.delete<dynamic>(
            Endpoints.inventoryAssignment(printerId, externalHolderUnit, 5),
            options: quiet,
          );
          await dio.delete<dynamic>(
            Endpoints.inventorySpool(spool.id),
            options: quiet,
          );
        });

        // Input 250, which the card files under tray externalSlotIndex(250).
        await source.assignSpool(
          SpoolAssignmentDraft(
            spoolId: spool.id,
            printerId: printerId,
            amsId: externalHolderUnit,
            trayId: externalSlotIndex(250),
          ),
        );
        final held = (await source.fetchAssignments(
          printerId: printerId,
        )).singleWhere((a) => a.spoolId == spool.id);
        expect((held.amsId, held.trayId), (externalHolderUnit, 5));
        expect(held.isRackExternal, isTrue);
        expect(held.extruder, isNull);
        // A Printbuddy's assignment row names no printer model.
        if (knowsH3c && contractFlavor != 'printbuddy') {
          expect(held.printerModel, 'H3C');
        }
      },
    );

    test('the drying sheet starts the AMS 3H on its drying zone', () async {
      if (!knowsH3c) {
        markTestSkipped('server predates the H3C (#3442)');
        return;
      }
      // Recorded by the card's drying test in printer_card_test.dart.
      final (:answer, :command) = await replayToPrinter(
        dio,
        serial: serial,
        recording: 'ams3h_drying_start',
        printerId: printerId,
        command: 'ams_filament_drying',
      );
      // `send_drying_command`: the firmware's own unit id and the zone that
      // holds two slots, and no spool turning on an AMS 3H.
      expect(command['ams_id'], 32);
      expect(command['zone_id'], 0);
      expect(command['mode'], 1);
      expect(command['rotate_tray'], isFalse);
      final query = answer.requestOptions.queryParameters;
      expect(command['temp'], query['temp']);
      expect(command['duration'], query['duration']);
    });

    // `_rack_change_filament`: Studio 02.09's direct-rack command. A load
    // targets the AMS 3H at its slot; an unload retracts feeder 255 - slot.
    for (final (recording, target, slotId) in [
      ('ams3h_load', 32, 3),
      ('ams3h_unload', 255, 252),
    ]) {
      test('$recording reaches the AMS 3H as Studio sends it', () async {
        if (!knowsH3c) {
          markTestSkipped('server predates the H3C (#3442)');
          return;
        }
        // Recorded by the card's AMS 3H slot tests in printer_card_test.dart.
        final command = (await replayToPrinter(
          dio,
          serial: serial,
          recording: recording,
          printerId: printerId,
          command: 'ams_change_filament',
        )).command;

        expect(command['ams_id'], 32);
        expect(command['target'], target);
        // Printbuddy's `ams_unload_filament` ignores the requested slot on a rack
        // printer and unloads the one on the toolhead (`tray_now`, 6 here, so
        // 255 - 6 = 249, not 255 - 3 = 252). Pinned, so a fix of it is noticed.
        expect(
          command['slot_id'],
          contractFlavor == 'printbuddy' && recording == 'ams3h_unload'
              ? 249
              : slotId,
        );
      });
    }

    // `ams_unload_all` (#3531): one `multi_slot_ams_change_filament` listing
    // every slot whose filament is in its hotend, as feeder 255 - slot.
    test(
      'ams3h_unload_all reaches the printer as its Unload All does',
      () async {
        if (!knowsH3c) {
          return markTestSkipped('server predates the H3C (#3442)');
        }
        final served = await contractServes(ServerFeature.ams3hUnloadAll);
        // Recorded by the card's Unload all test in printer_card_test.dart.
        if (!served) {
          final refused = await replayWrites(
            dio,
            recordedWrites('ams3h_unload_all'),
            item: printerId,
          );
          expect(refused.single.statusCode, anyOf(404, 405));
          return;
        }
        final (:answer, :command) = await replayToPrinter(
          dio,
          serial: serial,
          recording: 'ams3h_unload_all',
          printerId: printerId,
          command: 'multi_slot_ams_change_filament',
        );

        // The report's slots 0-6 and 8 are in their hotends (state 27); slot 7
        // holds nothing (state 160).
        const loaded = [0, 1, 2, 3, 4, 5, 6, 8];
        expect((answer.data as Map)['count'], loaded.length);
        expect(command['is_load'], isFalse);
        expect(
          [
            for (final r in command['request_array'] as List)
              ((r as Map)['ams_id'], r['slot_id']),
          ],
          [for (final slot in loaded) (32, 255 - slot)],
        );
      },
    );

    test('Unload all on a printer without an AMS 3H is a 400', () async {
      if (!await contractServes(ServerFeature.ams3hUnloadAll)) {
        return markTestSkipped('the server predates Unload all');
      }
      final printers = (await dio.get<List<dynamic>>(Endpoints.printers)).data!;
      final other =
          printers.cast<Map<String, dynamic>>().firstWhere(
                (p) => p['id'] != printerId,
              )['id']
              as int;

      final answer = await dio.post<dynamic>(
        Endpoints.amsUnloadAll(other),
        options: Options(validateStatus: (_) => true),
      );

      expect(answer.statusCode, 400, reason: '${answer.data}');
    });

    test('loading an AMS 3H slot that holds no filament is a 409', () async {
      if (!knowsH3c) {
        markTestSkipped('server predates the H3C (#3442)');
        return;
      }
      // Slot 8 of the report (state 160, no tray_type): global 28 + 7.
      final answer = await dio.post<dynamic>(
        Endpoints.amsLoad(printerId),
        queryParameters: {'tray_id': 35},
        options: Options(validateStatus: (_) => true),
      );
      expect(answer.statusCode, 409, reason: '${answer.data}');
    });

    // Last: it takes the filament out of every hotend of the report.
    test('Unload all with no slot in a hotend is a 409', () async {
      if (!await contractServes(ServerFeature.ams3hUnloadAll)) {
        return markTestSkipped('the server predates Unload all');
      }
      // The inlet is state 26; the same report with every slot held there.
      final atInlet = jsonDecode(jsonEncode(report)) as Map<String, Object?>;
      final unit = (((atInlet['ams'] as Map)['ams'] as List).single as Map);
      for (final tray in unit['tray'] as List) {
        (tray as Map)['state'] = 26;
      }
      await reportUntil(
        dio,
        printerId: printerId,
        serial: serial,
        report: atInlet,
        what: 'every slot at the inlet',
        ready: (s) {
          final slots = s.ams?.where((u) => u.id == 32).firstOrNull;
          return slots != null && !slots.hasRackSlotInHotend;
        },
      );

      final answer = await dio.post<dynamic>(
        Endpoints.amsUnloadAll(printerId),
        options: Options(validateStatus: (_) => true),
      );

      expect(answer.statusCode, 409, reason: '${answer.data}');
    });

    test('a rack slot reads its own hotend, and the calibration table says '
        'which hotend a profile is for', () async {
      // Slot 8 feeds the `HT01` hotend (id 23), whatever the toolhead wears.
      expect(status.rackHotendForSlot(32, 7)!.nozzle!.serialNumber, 'SN-23');
      expect(status.nozzleFlowFor(32, 7), NozzleFlow.tpu285);

      Map<String, Object?> entry(int index, int pos, String flow) => {
        'cali_idx': index,
        'filament_id': 'GFL99',
        'name': 'PLA',
        'k_value': '0.020000',
        'nozzle_id': '$flow-0.4',
        'nozzle_pos': pos,
        'nozzle_sn': 'SN-$pos',
      };

      final repo = AmsSlotConfigRepository(dio);
      late Future<List<KProfile>> read;
      final request = await firstRequest(serial, () async {
        read = repo.kProfiles(printerId, nozzleDiameter: '0.4');
        // Awaited below, once the printer has answered.
        read.ignore();
      }, where: (print) => print['command'] == 'extrusion_cali_get');
      await publishReport(serial, {
        'command': 'extrusion_cali_get',
        'sequence_id': request['sequence_id'],
        'nozzle_diameter': '0.4',
        'filaments': [
          entry(1, 23, 'HT00'),
          entry(2, 19, 'HS00'),
          entry(3, 19, 'HT00'),
        ],
      });
      final profiles = {for (final p in await read) p.slotId: p};

      expect(profiles[1]!.flow, NozzleFlow.tpu285);
      expect(profiles[2]!.flow, NozzleFlow.standard);

      final servesPosition = profiles[1]!.nozzlePos != null;
      final matching = matchKProfiles(
        profiles: profiles.values.toList(),
        presetFilamentId: 'GFL99',
        presetName: 'Generic PLA',
        fittedFlow: status.nozzleFlowFor(32, 7),
        hotend: 8,
      ).matching.map((p) => p.slotId);
      if (!servesPosition) {
        // A server before #3828: the flow still tells the nozzles apart, and
        // the two same-named TPU rows fold into one.
        expect(matching, [1]);
        markTestSkipped('server predates rack K profiles (#3828)');
        return;
      }
      expect(profiles[3]!.hotendNumber, 4);
      expect(matching, [1]);
    });

    test(
      'a spool calibration keeps the rack nozzle it was measured on',
      () async {
        final source = NativeInventorySource(dio);
        final spool = await source.createSpool(
          SpoolDraft(
            material: 'PLA',
            brand: 'H3C K ${DateTime.now().millisecondsSinceEpoch}',
            labelWeight: 1000,
          ),
        );
        addTearDown(
          () => dio.delete<dynamic>(
            Endpoints.inventorySpool(spool.id),
            options: Options(validateStatus: (_) => true),
          ),
        );
        // As the web's spool form files one; the app only reads them.
        await dio.put<dynamic>(
          Endpoints.inventorySpoolKProfiles(spool.id),
          data: [
            {
              'printer_id': printerId,
              'nozzle_diameter': '0.4',
              'k_value': 0.02,
              'cali_idx': 1,
              'nozzle_pos': 19,
            },
          ],
        );

        final read = (await source.fetchSpools())
            .singleWhere((s) => s.id == spool.id)
            .kProfiles
            .single;

        if (read.nozzlePos == null) {
          markTestSkipped('server predates rack K profiles (#3828)');
          return;
        }
        expect(read.nozzlePos, 19);
      },
    );

    test(
      'a kept calibration keeps the stored value of the slot\'s spool',
      () async {
        final source = NativeInventorySource(dio);
        final spool = await source.createSpool(
          SpoolDraft(
            material: 'PLA',
            brand: 'H3C keep ${DateTime.now().millisecondsSinceEpoch}',
            labelWeight: 1000,
          ),
        );
        final quiet = Options(validateStatus: (_) => true);
        addTearDown(() async {
          await dio.delete<dynamic>(
            Endpoints.inventoryAssignment(printerId, 32, 1),
            options: quiet,
          );
          await dio.delete<dynamic>(
            Endpoints.inventorySpool(spool.id),
            options: quiet,
          );
        });
        await source.assignSpool(
          SpoolAssignmentDraft(
            spoolId: spool.id,
            printerId: printerId,
            amsId: 32,
            trayId: 1,
          ),
        );

        // As the sheet sends it when it could not read the printer's table.
        final given = await AmsSlotConfigRepository(dio).configureSlot(
          printerId,
          amsId: 32,
          trayId: 1,
          configuration: SlotConfiguration.forPreset(
            preset: const AmsFilamentPreset(
              source: AmsPresetSource.builtin,
              id: 'GFL99',
              name: 'Generic PLA',
            ),
            colourHex: 'FFFFFF',
            nozzleDiameter: '0.4',
            keepCaliIdx: 4,
            keepK: 0.025,
            slotFilamentId: 'GFL99',
          ),
        );
        // Null from a server that answers without it.
        expect(given, anyOf('GFL99', isNull));

        final stored = (await source.fetchSpools())
            .singleWhere((s) => s.id == spool.id)
            .kProfiles;
        if (stored.isEmpty) {
          markTestSkipped('server does not record the choice with the spool');
          return;
        }
        expect(stored.single.kValue, 0.025);
      },
    );
  });
}
