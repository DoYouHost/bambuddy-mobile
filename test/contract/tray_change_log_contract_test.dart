import 'package:bambuddy_mobile/features/queue/queue_filaments.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// The trays a running print fed from, as the status route reports them: what
/// a printing queue row's chip follows to the backup spool (`backupTrays`). A
/// printer of its own, so the print it fakes leaves the seeded one alone.
void main() {
  group('tray_change_log', skip: brokerSkipReason, () {
    const serial = '00M09A000000034';
    late Dio dio;
    late int printerId;

    Map<String, Object?> tray(int id) => {
      'id': '$id',
      'state': 11,
      'tray_type': 'PLA',
      'tray_color': 'DE4343FF',
      'remain': 50,
    };

    Map<String, Object?> frame({required String trayNow, required int layer}) =>
        {
          'command': 'push_status',
          'gcode_state': 'RUNNING',
          'gcode_file': 'contract-backup.gcode',
          'subtask_name': 'contract-backup',
          'mc_percent': 10,
          'layer_num': layer,
          'total_layer_num': 500,
          'ams': {
            'tray_now': trayNow,
            'tray_exist_bits': 'f',
            'ams_exist_bits': '1',
            'ams': [
              {
                'id': '0',
                'humidity': '4',
                'temp': '25.0',
                'tray': [for (var i = 0; i < 4; i++) tray(i)],
              },
            ],
          },
        };

    setUpAll(() async {
      dio = await authenticatedDio();
      printerId = await createBrokerPrinter(
        dio,
        name: 'Contract tray change log',
        serial: serial,
      );
    });

    tearDownAll(() => dio.delete<void>('/api/v1/printers/$printerId'));

    test('a spool that runs out mid-print shows as the backup it handed '
        'over to', () async {
      // The print starts on A3, then A3 runs out and A2 takes over.
      final started = await reportUntil(
        dio,
        printerId: printerId,
        serial: serial,
        report: frame(trayNow: '2', layer: 0),
        what: 'the print to start on A3',
        ready: (s) => s.state == 'RUNNING' && s.trayNow == 2,
      );
      if (started.trayChangeLog == null) {
        markTestSkipped('server predates tray_change_log in the status');
        return;
      }
      // The printer reports the layer before the swap; the server logs a
      // change at the layer it already holds.
      await reportUntil(
        dio,
        printerId: printerId,
        serial: serial,
        report: frame(trayNow: '2', layer: 120),
        what: 'layer 120 on A3',
        within: const Duration(seconds: 20),
        ready: (s) => s.layerNum == 120,
      );
      final status = await reportUntil(
        dio,
        printerId: printerId,
        serial: serial,
        report: frame(trayNow: '1', layer: 120),
        what: 'the hand-over in the log',
        within: const Duration(seconds: 20),
        ready: (s) => (s.trayChangeLog?.length ?? 0) >= 2,
      );
      final log = status.trayChangeLog!;
      expect(log.first.$1, 2);
      expect(log.last, (1, 120));
      expect(backupTrays([2], log), {2: 1});
    });
  });
}
