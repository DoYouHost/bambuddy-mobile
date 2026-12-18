import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// The chamber target is offered where the status says
/// `supports_chamber_heater`, as the web offers it. So what has to hold on every
/// server is that the flag and the route agree. Which models they name is the
/// server's: the X1E joined with #3335, so 1.2.5 says no of it.
void main() {
  group('chamber heater', skip: brokerSkipReason, () {
    const serial = '03W00A000000044';
    final report = <String, Object?>{
      'command': 'push_status',
      'gcode_state': 'IDLE',
      'chamber_temper': 30,
    };

    late Dio dio;
    late int printerId;
    late PrinterStatus status;

    setUpAll(() async {
      dio = await authenticatedDio();
      printerId = await createBrokerPrinter(
        dio,
        name: 'Contract X1E',
        serial: serial,
        model: 'X1E',
      );
      status = await reportUntil(
        dio,
        printerId: printerId,
        serial: serial,
        report: report,
        what: 'the X1E',
        ready: (s) => s.connected == true,
      );
    });

    tearDownAll(() => dio.delete<void>('/api/v1/printers/$printerId'));

    test('the status says which printer heats its chamber', () async {
      // Said of every printer, so a missing key is a broken parse, not a no.
      expect(status.supportsChamberHeater, isNotNull);

      // The seeded X1C has a chamber sensor and no heater.
      final printers = PrintersRepository(dio);
      final x1c = (await printers.fetchPrinters()).firstWhere(
        (p) => p.model == 'X1C',
      );
      expect(
        (await printers.fetchStatus(x1c.id))?.supportsChamberHeater,
        isFalse,
      );
    });

    test('the sheet\'s target reaches an X1E where the flag says yes, and is '
        'refused where it says no', () async {
      // Recorded by the card's chamber test in printer_card_test.dart.
      if (status.supportsChamberHeater != true) {
        final refused = await replayWrites(
          dio,
          recordedWrites('chamber_target'),
          item: printerId,
        );
        expect(
          refused.single.statusCode,
          400,
          reason: '${refused.single.data}',
        );
        return;
      }
      final (answer: _, :command) = await replayToPrinter(
        dio,
        serial: serial,
        recording: 'chamber_target',
        printerId: printerId,
        command: 'gcode_line',
      );

      expect(command['param'], contains('M141 S45'));
    });
  });
}
