import 'package:bambuddy_mobile/core/ams/filament_mapping.dart';
import 'package:bambuddy_mobile/core/ams/slot_addressing.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/printers/nozzle_rack.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// The P3C and its seven-slot AMS 3P (server #3737) as the app reads and drives
/// them. The report is `FRAME` from the server's `test_p3c_ams3p.py` (firmware
/// 01.01.00.00), with the hotends of `test_p3c_ams3p_load_unload_3737.py`
/// extended to slots 0-3 in their hotends, so slot 4 (the card tests' slot) is
/// one a load and an unload both name.
///
/// A printer of its own, deleted afterwards, as in `h3c_contract_test.dart`.
void main() {
  group('P3C', skip: brokerSkipReason, () {
    const serial = '33189A000000033';
    const colours = [
      '00AE42FF',
      '5E43B7FF',
      'F4EE2AFF',
      'FFFFFFFF',
      'BB3D43FF',
    ];

    Map<String, Object?> tray(int slot) => slot < colours.length
        ? {
            'id': '$slot',
            'state': 283,
            'tray_type': 'PLA',
            'tray_color': colours[slot],
            'tray_info_idx': 'GFA00',
            'remain': 93,
            'tag_uid': '0000000000000000',
          }
        : {
            'id': '$slot',
            'state': 27,
            'tray_type': '',
            'remain': -1,
            'tag_uid': '0000000000000000',
          };

    final report = <String, Object?>{
      'command': 'push_status',
      'device': {
        'nozzle': {
          'exist': 0x1F0000,
          'info': [
            for (var slot = 0; slot < 5; slot++)
              {
                'id': 16 + slot,
                'addr_id': slot,
                'type': 'HS01',
                'diameter': 0.4,
                // The hotend names the slot it holds, or an empty input.
                'snow': slot < 4
                    ? (33 << 8) | slot
                    : ((255 - slot) << 8) | 0xFF,
              },
          ],
        },
      },
      'ams': {
        'tray_now': '3',
        'ams': [
          {
            'id': '33',
            'info': '140001007',
            'humidity_raw': '27',
            'temp': '33.0',
            'tray': [for (var slot = 0; slot < 7; slot++) tray(slot)],
          },
        ],
      },
      'vt_tray': [
        for (var id = 249; id <= 255; id++)
          {'id': '$id', 'tray_type': '', 'remain': -1},
      ],
    };

    late Dio dio;
    late int printerId;
    late PrinterStatus status;
    // Whether the server knows the AMS 3P's commands: it then says which slot
    // is in its hotend.
    late bool sendsInHotend;

    setUpAll(() async {
      dio = await authenticatedDio();
      final created = (await dio.post<Map<String, dynamic>>(
        '/api/v1/printers/',
        data: {
          'name': 'Contract P3C',
          'serial_number': serial,
          'ip_address': contractBrokerIp,
          'access_code': '12345678',
          'model': 'P3C',
        },
      )).data!;
      printerId = created['id'] as int;
      final printers = PrintersRepository(dio);

      status = await pollUntil(
        'the AMS 3P',
        () async {
          await publishReport(serial, report);
          final s = await printers.fetchStatus(printerId);
          final unit = s?.ams?.where((u) => u.id == 33).firstOrNull;
          return (unit?.trays?.length ?? 0) == 7 ? s : null;
        },
        within: const Duration(seconds: 30),
        every: const Duration(seconds: 2),
      );

      final raw = (await dio.get<Map<String, dynamic>>(
        '/api/v1/printers/$printerId/status',
      )).data!;
      final unit = (raw['ams'] as List).cast<Map<String, dynamic>>().single;
      sendsInHotend = (unit['tray'] as List)
          .cast<Map<String, dynamic>>()
          .first
          .containsKey('in_hotend');
    });

    tearDownAll(() => dio.delete<void>('/api/v1/printers/$printerId'));

    test('the AMS 3P reaches the app numbered as on the web', () {
      final unit = status.ams!.singleWhere((u) => u.id == 33);

      // Unit 33 is the AMS 3P by its id alone, on any server.
      expect(amsUnitName(unit.id!, amsType: unit.amsType), 'AMS 3P');
      expect(status.trayLayout.rack, isTrue);
      expect(status.trayLayout.rackSlots, 7);
      expect(
        [for (final f in buildLoadedFilaments(status)) f.globalTrayId],
        [37, 38, 39, 40, 41],
        reason: 'slots 6 and 7 are empty',
      );
      expect(
        rackCardPositions(
          status.nozzleRack,
          rackPrinter: true,
          rackSize: status.trayLayout.rackSlots,
        ),
        hasLength(7),
      );
    });

    test('in_hotend says which slots are loaded, whatever their state', () {
      final unit = status.ams!.singleWhere((u) => u.id == 33);
      if (!sendsInHotend) {
        // The app offers such a server no Load, Unload or Unload all.
        expect(unit.takesSlotCommands, isFalse);
        expect(unit.hasRackSlotInHotend, isFalse);
        markTestSkipped('server predates the AMS 3P commands (#3737)');
        return;
      }
      expect(
        [for (final t in unit.trays!) t.inHotend],
        [true, true, true, true, false, false, false],
      );
      expect(unit.takesSlotCommands, isTrue);
      expect(unit.hasRackSlotInHotend, isTrue);
    });

    // A load targets the unit at its slot; an unload retracts feeder 255 - slot.
    for (final (recording, target, slotId) in [
      ('ams3p_load', 33, 3),
      ('ams3p_unload', 255, 252),
    ]) {
      test('$recording reaches the AMS 3P as Studio sends it', () async {
        if (!sendsInHotend) {
          markTestSkipped('server predates the AMS 3P commands (#3737)');
          return;
        }
        // Recorded by the card's AMS 3P slot tests in printer_card_test.dart.
        final sent = recordedWrites(recording);
        late List<Response<dynamic>> answers;
        final command = await firstRequest(
          serial,
          () async => answers = await replayWrites(dio, sent, item: printerId),
          where: (print) => print['command'] == 'ams_change_filament',
        );

        expect(
          answers.single.statusCode,
          200,
          reason: '${answers.single.data}',
        );
        expect(command['ams_id'], 33);
        expect(command['target'], target);
        expect(command['slot_id'], slotId);
      });
    }

    test('Unload all lists only the slots in their hotends', () async {
      if (!sendsInHotend ||
          !(await contractServerVersion()).supports(
            ServerFeature.ams3hUnloadAll,
          )) {
        return markTestSkipped('server predates the AMS 3P commands (#3737)');
      }
      // The write of the card's Unload all, the same route for both rack AMS.
      final sent = recordedWrites('ams3h_unload_all');
      late List<Response<dynamic>> answers;
      final command = await firstRequest(
        serial,
        () async => answers = await replayWrites(dio, sent, item: printerId),
        where: (print) => print['command'] == 'multi_slot_ams_change_filament',
      );

      expect(answers.single.statusCode, 200, reason: '${answers.single.data}');
      expect((answers.single.data as Map)['count'], 4);
      expect(
        [
          for (final r in command['request_array'] as List)
            ((r as Map)['ams_id'], r['slot_id']),
        ],
        [for (var slot = 0; slot < 4; slot++) (33, 255 - slot)],
      );
    });

    test('loading an AMS 3P slot with no filament is a 409', () async {
      if (!sendsInHotend) {
        markTestSkipped('server predates the AMS 3P commands (#3737)');
        return;
      }
      // Slot 6 (no tray_type): global 37 + 5.
      final answer = await dio.post<dynamic>(
        '/api/v1/printers/$printerId/ams/load',
        queryParameters: {'tray_id': 42},
        options: Options(validateStatus: (_) => true),
      );
      expect(answer.statusCode, 409, reason: '${answer.data}');
    });
  });
}
