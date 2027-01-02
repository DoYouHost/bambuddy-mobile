import 'dart:io';

import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/discovery.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_create.dart';
import 'package:bambuddy_mobile/core/models/printer_provider.dart';
import 'package:bambuddy_mobile/data/discovery_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// The add and edit form's writes (`add_printer_provider_test.dart`,
/// `edit_printer_provider_test.dart`) replayed on a Printbuddy with a real
/// Moonraker and OctoPrint behind it. The stack already holds a printer at each
/// address, and the server derives a serial from `ip_address`, so the replay
/// gives each new printer an address of its own and points `api_url` at the
/// stand-in. Everything else is what the form sent.
void main() {
  group('printbuddy printer form', skip: flavorSkipReason('printbuddy'), () {
    late Dio dio;
    late PrintersRepository printers;
    final created = <int>[];
    final klipperUrl = Platform.environment['BAMBUDDY_CONTRACT_KLIPPER_URL'];
    final octoUrl = Platform.environment['BAMBUDDY_CONTRACT_OCTOPRINT_URL'];
    final octoKey = Platform.environment['BAMBUDDY_CONTRACT_OCTOPRINT_KEY'];

    setUpAll(() async {
      dio = await authenticatedDio();
      printers = PrintersRepository(dio);
    });

    tearDown(() async {
      for (final id in created) {
        await dio.delete<Object>(
          Endpoints.printer(id),
          options: Options(validateStatus: (_) => true),
        );
      }
      created.clear();
    });

    Future<Response<dynamic>> addAs(
      String recording,
      Map<String, Object?> over, {
      List<String> drop = const [],
    }) async {
      final [write] = recordedWrites(recording);
      final answer = (await replayWrites(dio, [
        (
          method: write.method,
          path: write.path,
          body: {...(write.body as Map<String, dynamic>), ...over}
            ..removeWhere((k, _) => drop.contains(k)),
          query: null,
        ),
      ])).single;
      if (answer.data case {'id': final int id}) created.add(id);
      return answer;
    }

    test(
      'the Klipper the form sends is created, and reads back as sent',
      () async {
        final answer = await addAs(
          'add_printer_klipper',
          {'ip_address': 'klipper-replay', 'api_url': klipperUrl},
          drop: ['auth_token'],
        );
        expect(answer.statusCode, anyOf(200, 201), reason: '${answer.data}');

        final row = (await printers.fetchPrinters()).singleWhere(
          (p) => p.id == created.single,
        );
        expect(row.provider, PrinterProvider.klipper);
        expect(row.apiUrl, klipperUrl);
        expect(row.powerWatts, 150);
        expect(row.providerOptions, isNull);
        expect(row.servedKeys, contains(PrinterKey.powerWatts));
      },
    );

    test(
      'the OctoPrint the form sends is created from its URL and key',
      () async {
        final answer = await addAs('add_printer_octoprint', {
          'ip_address': 'octoprint-replay',
          'api_url': octoUrl,
          'auth_token': octoKey,
        });
        expect(answer.statusCode, anyOf(200, 201), reason: '${answer.data}');
        final row = (await printers.fetchPrinters()).singleWhere(
          (p) => p.id == created.single,
        );
        expect(row.provider, PrinterProvider.octoprint);
      },
    );

    test(
      'a key OctoPrint refuses is named, not blamed on the address',
      () async {
        await expectLater(
          printers.createPrinter(
            PrinterCreate(
              name: 'Ender',
              ipAddress: 'octoprint-wrong-key',
              provider: PrinterProvider.octoprint,
              apiUrl: octoUrl,
              authToken: 'not-the-key',
            ),
          ),
          throwsA(
            isA<CreatePrinterException>().having(
              (e) => e.reason,
              'reason',
              CreatePrinterFailure.octoprintKeyRejected,
            ),
          ),
        );
      },
    );

    test('a token Moonraker refuses is a connection failure', () async {
      await expectLater(
        printers.createPrinter(
          PrinterCreate(
            name: 'Voron',
            ipAddress: 'klipper-wrong-token',
            provider: PrinterProvider.klipper,
            apiUrl: klipperUrl,
            authToken: 'not-the-token',
          ),
        ),
        throwsA(
          isA<CreatePrinterException>().having(
            (e) => e.reason,
            'reason',
            CreatePrinterFailure.connectionFailed,
          ),
        ),
      );
    });

    test('a Klipper nobody answers for is a connection failure', () async {
      await expectLater(
        printers.createPrinter(
          const PrinterCreate(
            name: 'Ghost',
            ipAddress: 'ghost-klipper',
            provider: PrinterProvider.klipper,
            apiUrl: 'http://127.0.0.1:9',
          ),
        ),
        throwsA(
          isA<CreatePrinterException>().having(
            (e) => e.reason,
            'reason',
            CreatePrinterFailure.connectionFailed,
          ),
        ),
      );
    });

    test('an edit keeps provider_options, and replaces them when sent', () async {
      await addAs(
        'add_printer_klipper',
        {'ip_address': 'klipper-replay', 'api_url': klipperUrl},
        drop: ['auth_token'],
      );
      final id = created.single;
      Future<Printer> row() async =>
          (await printers.fetchPrinters()).singleWhere((p) => p.id == id);

      // The edit the form sends when only the user name changed (recorded for a
      // PrusaLink: the server stores options without checking the provider).
      final [edit] = recordedWrites('edit_printer_prusalink');
      final sent = await replayWrites(
        dio,
        [(method: edit.method, path: edit.path, body: edit.body, query: null)],
        item: id,
        ids: {'ip_address': 'klipper-replay'},
      );
      expect(sent.single.statusCode, 200, reason: '${sent.single.data}');
      expect((await row()).providerOptions, contains('"username":"op"'));
      expect((await row()).providerOptions, contains('prusalink_api_mode'));

      // The edit that touches nothing of the provider's: PATCH keeps what it
      // was not sent.
      await printers.updatePrinter(
        id,
        const PrinterUpdate(
          name: 'Voron',
          ipAddress: 'klipper-replay',
          autoArchive: true,
          isActive: true,
          location: null,
        ),
      );
      expect((await row()).providerOptions, contains('"username":"op"'));
      expect((await row()).apiUrl, klipperUrl);
    });

    Future<List<DiscoveredPrinter>> scan(DiscoveryKind kind, String url) async {
      final discovery = DiscoveryRepository(dio);
      // The stand-ins sit on the docker bridge's /24; the one the server
      // reports is a /16, which would take minutes to walk.
      final host = Uri.parse(url).host;
      final subnet = '${host.substring(0, host.lastIndexOf('.'))}.0/24';
      await discovery.startScan(subnet, timeout: 0.5, kind: kind);
      return pollUntil('the $kind scan to finish', () async {
        final status = await discovery.scanStatus(kind: kind);
        return status.running
            ? null
            : await discovery.discoveredPrinters(kind: kind);
      }, within: const Duration(seconds: 90));
    }

    test('a Klipper scan finds the stand-in, with its URL', () async {
      final found = await scan(DiscoveryKind.moonraker, klipperUrl!);
      expect(found.map((p) => p.apiUrl), contains(klipperUrl));
    });

    test('an OctoPrint scan finds the stand-in, with its URL', () async {
      final found = await scan(DiscoveryKind.octoprint, octoUrl!);
      expect(found.map((p) => p.apiUrl), contains(octoUrl));
    });

    test(
      'an api_url sent as null is stored as null, the default again',
      () async {
        await addAs(
          'add_printer_klipper',
          {'ip_address': 'klipper-replay', 'api_url': klipperUrl},
          drop: ['auth_token'],
        );
        final id = created.single;
        await printers.updatePrinter(
          id,
          const PrinterUpdate(
            name: 'Voron',
            ipAddress: 'klipper-replay',
            autoArchive: true,
            isActive: true,
            location: null,
            clearApiUrl: true,
          ),
        );
        final row = (await printers.fetchPrinters()).singleWhere(
          (p) => p.id == id,
        );
        expect(row.apiUrl, isNull);
      },
    );

    test(
      'the key is stored, and the app never carries it out of a row',
      () async {
        await addAs('add_printer_octoprint', {
          'ip_address': 'octoprint-replay',
          'api_url': octoUrl,
          'auth_token': octoKey,
        });
        final list = await dio.get<List<dynamic>>(Endpoints.printers);
        final raw = (list.data!).cast<Map<String, dynamic>>().singleWhere(
          (r) => r['id'] == created.single,
        );
        // The server hands it to whoever may update a printer; that is why no
        // model reads it.
        expect(raw['auth_token'], octoKey);

        final row = Printer.fromJson(raw);
        expect(row.toString(), isNot(contains(octoKey!)));
        final body = PrinterUpdate(
          name: row.name,
          autoArchive: true,
          isActive: true,
          location: null,
          served: row.servedKeys,
        ).toJson();
        expect(body.keys, isNot(contains('auth_token')));
      },
    );
  });
}
