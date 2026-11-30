import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// A slot that holds a spool the printer cannot name (#2527) against one that
/// is empty: what `AmsTray.emptyKind` reads off the status route. A printer of
/// its own, so the report leaves the seeded one alone.
void main() {
  group('unconfigured AMS slot', skip: brokerSkipReason, () {
    const serial = '00M09A000000033';
    late Dio dio;
    late int printerId;
    late PrinterStatus status;

    // Slot 1 named, slot 2 blank but present (bit 1 set), slot 3 blank and
    // absent; states as a firmware without the bitmask would say it.
    final report = <String, Object?>{
      'command': 'push_status',
      'ams': {
        'tray_now': '255',
        'tray_exist_bits': '3',
        'ams_exist_bits': '1',
        'ams': [
          {
            'id': '0',
            'humidity': '4',
            'temp': '25.0',
            'tray': [
              {
                'id': '0',
                'state': 11,
                'tray_type': 'PLA',
                'tray_color': 'DE4343FF',
                'remain': 80,
              },
              {'id': '1', 'state': 11},
              {'id': '2', 'state': 9},
            ],
          },
        ],
      },
    };

    setUpAll(() async {
      dio = await authenticatedDio();
      printerId = await createBrokerPrinter(
        dio,
        name: 'Contract unconfigured slot',
        serial: serial,
      );
      status = await reportUntil(
        dio,
        printerId: printerId,
        serial: serial,
        report: report,
        what: 'the AMS',
        ready: (s) => s.ams?.firstOrNull?.trays?.length == 3,
      );
    });

    tearDownAll(() => dio.delete<void>('/api/v1/printers/$printerId'));

    test('a present blank spool reads unconfigured, an absent one empty', () {
      final trays = status.ams!.single.trays!;
      expect(trays[0].emptyKind, isNull);
      expect(trays[1].emptyKind, EmptySlotKind.unconfigured);
      expect(trays[2].emptyKind, EmptySlotKind.empty);
    });
  });
}
