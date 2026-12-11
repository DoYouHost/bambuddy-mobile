import 'package:bambuddy_mobile/core/api/api_client.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_create.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// What the app meets on a Printbuddy server, read through its own client and
/// models. `tool/contract_stack.sh up printbuddy` seeds one printer per provider
/// that can be tested against the real thing: a Bambu on the stand-in broker, a
/// Moonraker on a simulated Klipper, an OctoPrint on its virtual printer. See
/// docs/printbuddy-support.md, stage 0.
///
/// The names `klipper` and `octoprint` are Printbuddy's `provider` values
/// (`printbuddy/services/printer_providers/factory.py::SUPPORTED_PROVIDERS`).
void main() {
  group('printbuddy smoke', skip: flavorSkipReason('printbuddy'), () {
    late Dio dio;
    late PrintersRepository printers;
    late List<Map<String, dynamic>> rawRows;

    setUpAll(() async {
      dio = await authenticatedDio();
      printers = PrintersRepository(dio);
      final res = await dio.get<List<dynamic>>(Endpoints.printers);
      rawRows = [
        for (final row in res.data ?? const []) row as Map<String, dynamic>,
      ];
    });

    test(
      'it names itself in /updates/version, with a version string',
      () async {
        final bare = createBareDio()..options.baseUrl = contractBaseUrl;
        final res = await bare.get<Map<String, dynamic>>(
          Endpoints.updatesVersion,
        );
        final body = res.data!;

        expect(body['version'], isA<String>());
        expect(
          (body['repo'] as String).split('/').last.toLowerCase(),
          'printbuddy',
        );
      },
    );

    test('there is one printer per provider that can be tested', () {
      expect(rawRows.map((r) => r['provider']).toSet(), {
        'bambu',
        'klipper',
        'octoprint',
      }, reason: 'the stack seeds exactly these three');
    });

    test('every printer row decodes through the app model', () async {
      final all = await printers.fetchPrinters();

      expect(all, hasLength(rawRows.length));
      expect(all.map((p) => p.id).toSet(), rawRows.map((r) => r['id']).toSet());
    });

    test(
      'every printer reports a status the app decodes and is connected',
      () async {
        for (final row in rawRows) {
          final id = row['id'] as int;
          // A provider's client reconnects on its own schedule
          // (`reconnect_interval_seconds`), so a printer can be between two
          // sessions when the test asks; wait for it rather than call that a
          // failure.
          final status = await pollUntil(
            '${row['provider']} printer $id to be connected',
            () async {
              final s = await printers.fetchStatus(id);
              return s?.connected == true ? s : null;
            },
            within: const Duration(seconds: 45),
          );

          expect(status.connected, isTrue, reason: '${row['provider']}');
        }
      },
    );

    test(
      'a non-Bambu printer speaks Bambu\'s state vocabulary, with no AMS or HMS',
      () async {
        // PrintMonitor and every card read `state` as a string
        // (printer_status.dart); Printbuddy maps Moonraker and OctoPrint onto it
        // (printbuddy/services/printer_providers/moonraker.py). Nothing is claimed about a print in
        // progress here, only that an idle one reads as the app expects.
        const vocabulary = {'IDLE', 'RUNNING', 'PAUSE', 'FINISH', 'FAILED'};
        for (final row in rawRows.where((r) => r['provider'] != 'bambu')) {
          final id = row['id'] as int;
          final status = await pollUntil(
            '${row['provider']} printer $id to report a state',
            () async {
              final s = await printers.fetchStatus(id);
              return s?.connected == true && s?.state != null ? s : null;
            },
            within: const Duration(seconds: 45),
          );

          expect(
            vocabulary,
            contains(status.state),
            reason: '${row['provider']}',
          );
          expect(status.ams ?? const <AmsUnit>[], isEmpty);
          expect(status.hmsErrors ?? const <HmsError>[], isEmpty);
        }
      },
    );

    test('an edit never writes the provider\'s API secret back', () async {
      // The server returns auth_token to callers with printers:update, and
      // `Printer.servedKeys` lists every key a row carried, that one included.
      // `PrinterUpdate.toJson` only lets the keys of `PrinterKey` through, so
      // the secret is neither modelled nor echoed; this keeps it that way.
      final row = <String, dynamic>{
        ...rawRows.first,
        'auth_token': 'sekret-token-value',
      };

      final printer = Printer.fromJson(row);
      final body = PrinterUpdate(
        name: printer.name,
        ipAddress: printer.ipAddress ?? '',
        autoArchive: true,
        isActive: true,
        location: null,
        served: printer.servedKeys,
      ).toJson();

      expect(printer.servedKeys, contains('auth_token'));
      expect(body.keys, isNot(contains('auth_token')));
      expect(body.toString(), isNot(contains('sekret-token-value')));
      expect(printer.toString(), isNot(contains('sekret-token-value')));
    });
  });
}
