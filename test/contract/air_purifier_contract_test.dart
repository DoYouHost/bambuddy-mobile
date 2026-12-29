import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/air_purifier.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/data/printer_commands_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// The E1 Air Purifier (#4064): its state on a printer's status and the mode
/// route. A server before it sends no `air_purifier` key and has no route.
void main() {
  group('air purifier contract', skip: brokerSkipReason, () {
    const serial = '22E00A4064000001';
    // `print.aux` bit 37: the purifier is in place.
    const attached = <String, Object?>{
      'command': 'push_status',
      'gcode_state': 'IDLE',
      'aux': '2000000000',
      'device': {
        'aps': {'pm': 64, 'rpm': 1800, 'f_use': 180, 'f_to': 720, 'gear': 15},
      },
    };
    late Dio dio;
    late PrinterCommandsRepository commands;
    late int printerId;
    late bool served;

    setUpAll(() async {
      dio = await authenticatedDio();
      commands = PrinterCommandsRepository(dio);
      printerId = await createBrokerPrinter(
        dio,
        name: 'air-purifier',
        serial: serial,
        model: 'P3C',
      );
      final raw = (await dio.get<Map<String, dynamic>>(
        Endpoints.printerStatus(printerId),
      )).data!;
      served = raw.containsKey('air_purifier');
    });

    tearDownAll(() => dio.delete<dynamic>(Endpoints.printer(printerId)));

    Future<PrinterStatus> reported(
      Map<String, Object?> report,
      String what,
      bool Function(PrinterStatus status) ready,
    ) => reportUntil(
      dio,
      printerId: printerId,
      serial: serial,
      report: report,
      what: what,
      ready: ready,
    );

    test('without one there is no state and the route refuses', () async {
      final status = await reported(
        const {'command': 'push_status', 'gcode_state': 'IDLE', 'aux': '0'},
        'the printer connected',
        (s) => s.connected == true,
      );
      expect(status.airPurifier, isNull);
      await expectLater(
        commands.setAirPurifierMode(printerId, AirPurifierMode.silent),
        throwsA(
          isA<ApiException>().having(
            (e) => e.statusCode,
            'status',
            // An older server has no route.
            served ? 400 : anyOf(404, 405),
          ),
        ),
      );
    });

    test('a report of one reaches the status', () async {
      if (!served) return markTestSkipped('server before #4064');
      final p = (await reported(
        attached,
        'the purifier on the status',
        (s) => s.airPurifier?.pm25 != null,
      )).airPurifier!;
      expect(p.knownMode, AirPurifierMode.auto);
      expect(p.pm25, 64);
      expect(p.fanRpm, 1800);
      expect(p.filterUsed, 180);
      expect(p.filterLife, 720);
      expect(p.filterUsedPercent, 25);
      expect(p.tone, AirPurifierTone.elevated);
    });

    test('each mode reaches the printer as its gear', () async {
      if (!served) return markTestSkipped('server before #4064');
      await reported(
        attached,
        'the purifier on the status',
        (s) => s.airPurifier != null,
      );
      const gears = {
        AirPurifierMode.auto: '15',
        AirPurifierMode.max: '3',
        AirPurifierMode.standard: '2',
        AirPurifierMode.silent: '1',
        AirPurifierMode.off: '0',
      };
      for (final mode in AirPurifierMode.values) {
        final command = await firstRequest(
          serial,
          () => commands.setAirPurifierMode(printerId, mode),
          where: (print) => print['command'] == 'part_control',
        );
        expect(command['module'], 'aps');
        expect(command['action'], gears[mode], reason: mode.wire);
      }
      // The server answers with the mode it sent, over older reports.
      final status = await reported(
        attached,
        'the sent mode',
        (s) => s.airPurifier != null,
      );
      expect(status.airPurifier!.knownMode, AirPurifierMode.off);
    });

    test('what the sheet sends reaches the printer', () async {
      if (!served) return markTestSkipped('server before #4064');
      await reported(
        attached,
        'the purifier on the status',
        (s) => s.airPurifier != null,
      );
      late Response<dynamic> answer;
      final command = await firstRequest(
        serial,
        () async => answer = (await replayWrites(
          dio,
          recordedWrites('air_purifier'),
          item: printerId,
        )).single,
        where: (print) => print['command'] == 'part_control',
      );
      expect(answer.statusCode, 200, reason: '${answer.data}');
      expect(command['action'], '1');
    });

    test('an unplugged one leaves the status', () async {
      if (!served) return markTestSkipped('server before #4064');
      await reported(
        attached,
        'the purifier on the status',
        (s) => s.airPurifier != null,
      );
      await reported(
        const {'command': 'push_status', 'aux': '0'},
        'the purifier gone',
        (s) => s.airPurifier == null,
      );
    });
  });
}
