import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/discovery.dart';
import 'package:bambuddy_mobile/data/discovery_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/add_printer_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:material_ui/material_ui.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';

const _created = {'id': 9, 'name': 'Printer'};

/// A refusal as the server words it, `detail` being what the form classifies.
Map<String, Object?> _refusal(Map<String, Object?> detail) => {
  'detail': detail,
};

void main() {
  late DioAdapter server;
  late RequestLog log;

  Future<void> pump(
    WidgetTester tester, {
    Printer? printer,
    bool providers = true,
    double textScale = 1,
  }) async {
    usePhoneWindow(tester, dp: 3000);
    final dio = testDio();
    server = mockServer(dio);
    log = captureRequests(dio);
    await pumpPhone(
      tester,
      AddPrinterScreen(printer: printer),
      builder: textScaled(textScale),
      overrides: <Override>[
        noServerProfileOverride,
        printersRepositoryProvider.overrideWithValue(PrintersRepository(dio)),
        printerProvidersProvider.overrideWithValue(AsyncData(providers)),
        discoveryRepositoryProvider.overrideWithValue(_StubDiscovery(dio)),
        fixedDashboardOverride(),
        serverSettingsOverride(const {'currency': 'PLN'}),
      ],
    );
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  String typed(WidgetTester tester, String label) =>
      tester.widget<TextFormField>(field(label)).controller!.text;

  Future<void> choose(WidgetTester tester, String id) async {
    await tester.tap(byLogId('add_printer.provider'));
    await tester.pumpAndSettle();
    final item = byLogId('add_printer.provider.$id').last;
    await tester.ensureVisible(item);
    await tester.pumpAndSettle();
    await tester.tap(item);
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String label, String text) async {
    await tester.ensureVisible(field(label));
    await tester.enterText(field(label), text);
  }

  Future<void> submit(WidgetTester tester) async {
    final button = byLogId('add_printer.submit');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  group('the type of printer', () {
    testWidgets('a server that has no providers is not asked', (tester) async {
      await pump(tester, providers: false);
      expect(byLogId('add_printer.provider'), findsNothing);
      expect(field(pl.addPrinterSerial), findsOneWidget);
      expect(field(pl.addPrinterAccessCode), findsOneWidget);
    });

    testWidgets('one that has them opens on a Bambu, form unchanged', (
      tester,
    ) async {
      await pump(tester);
      expect(byLogId('add_printer.provider'), findsOneWidget);
      expect(byLogId('add_printer.scan_network'), findsOneWidget);
      expect(field(pl.addPrinterSerial), findsOneWidget);
      expect(field(pl.addPrinterAccessCode), findsOneWidget);
      expect(find.text(pl.addPrinterConnectionNote), findsOneWidget);
    });

    testWidgets('a Klipper has no serial, access code or Bambu diagnostic', (
      tester,
    ) async {
      await pump(tester);
      await choose(tester, 'klipper');
      expect(field(pl.addPrinterSerial), findsNothing);
      expect(field(pl.addPrinterAccessCode), findsNothing);
      expect(find.text(pl.addPrinterDiagnostic), findsNothing);
      expect(field(pl.addPrinterHost), findsOneWidget);
      expect(field(pl.addPrinterApiUrl), findsOneWidget);
      expect(field(pl.addPrinterTokenOptional), findsOneWidget);
      expect(find.text(pl.addPrinterConnectionNoteHttp), findsOneWidget);
    });

    testWidgets('an OctoPrint asks for a URL and a key, and no host', (
      tester,
    ) async {
      await pump(tester);
      await choose(tester, 'octoprint');
      expect(field(pl.addPrinterHost), findsNothing);
      expect(field(pl.addPrinterOctoprintUrl), findsOneWidget);
      expect(field(pl.addPrinterApiKey), findsOneWidget);
    });

    testWidgets('PrusaLink adds a user name; Prusa Connect a UUID', (
      tester,
    ) async {
      await pump(tester);
      await choose(tester, 'prusalink');
      expect(field(pl.addPrinterUsername), findsOneWidget);
      expect(field(pl.addPrinterPassword), findsOneWidget);
      await choose(tester, 'prusaconnect');
      expect(field(pl.addPrinterPrinterUuid), findsOneWidget);
      expect(field(pl.addPrinterAccessToken), findsOneWidget);
      expect(field(pl.addPrinterUsername), findsNothing);
      await choose(tester, 'elegoo_sdcp');
      expect(field(pl.addPrinterHost), findsOneWidget);
      expect(find.byType(TextFormField), findsWidgets);
      expect(field(pl.addPrinterApiKey), findsNothing);
      expect(field(pl.addPrinterAccessToken), findsNothing);
    });
  });

  group('finding one on the network', () {
    setUp(_StubDiscovery.started.clear);

    Future<void> scan(WidgetTester tester) async {
      await tester.ensureVisible(byLogId('add_printer.scan_network'));
      await tester.tap(byLogId('add_printer.scan_network'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
    }

    testWidgets('a Klipper scan asks for Klipper machines and fills the form', (
      tester,
    ) async {
      await pump(tester);
      await choose(tester, 'klipper');
      await scan(tester);
      expect(_StubDiscovery.started, [
        (DiscoveryKind.moonraker, '192.168.1.0/24'),
      ]);

      await tester.tap(byLogId('add_printer.discovered'));
      await tester.pumpAndSettle();
      expect(typed(tester, pl.addPrinterHost), '192.168.1.30');
      expect(typed(tester, pl.addPrinterApiUrl), 'http://192.168.1.30:7125');
      expect(typed(tester, pl.addPrinterName), 'Moonraker (192.168.1.30)');
      expect(field(pl.addPrinterSerial), findsNothing);
    });

    testWidgets('an OctoPrint scan fills its URL, which is all it has', (
      tester,
    ) async {
      await pump(tester);
      await choose(tester, 'octoprint');
      await scan(tester);
      expect(_StubDiscovery.started.single.$1, DiscoveryKind.octoprint);

      await tester.tap(byLogId('add_printer.discovered'));
      await tester.pumpAndSettle();
      expect(
        typed(tester, pl.addPrinterOctoprintUrl),
        'http://192.168.1.31:5000',
      );
      expect(field(pl.addPrinterHost), findsNothing);
    });

    testWidgets('what one kind found is gone when another is chosen', (
      tester,
    ) async {
      await pump(tester);
      await choose(tester, 'klipper');
      await scan(tester);
      expect(byLogId('add_printer.discovered'), findsOneWidget);

      await choose(tester, 'octoprint');
      expect(byLogId('add_printer.discovered'), findsNothing);
    });

    testWidgets('the type cannot change under a scan that is running', (
      tester,
    ) async {
      await pump(tester);
      await choose(tester, 'klipper');
      await tester.ensureVisible(byLogId('add_printer.scan_network'));
      await tester.tap(byLogId('add_printer.scan_network'));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(byLogId('add_printer.provider'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 100));
      expect(byLogId('add_printer.provider.octoprint'), findsNothing);

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
    });

    testWidgets('a provider the server cannot scan for has no scan', (
      tester,
    ) async {
      await pump(tester);
      for (final id in ['prusalink', 'prusaconnect', 'elegoo_sdcp']) {
        await choose(tester, id);
        expect(byLogId('add_printer.scan_network'), findsNothing, reason: id);
      }
    });

    testWidgets('the Bambu ports note is for a Bambu', (tester) async {
      await pump(tester);
      expect(find.text(pl.addPrinterSubnetCustomNote), findsOneWidget);
      await choose(tester, 'klipper');
      expect(find.text(pl.addPrinterSubnetCustomNote), findsNothing);
    });
  });

  group('adding one', () {
    testWidgets('a Klipper goes out as the server reads it', (tester) async {
      await pump(tester);
      await choose(tester, 'klipper');
      await type(tester, pl.addPrinterName, 'Voron');
      await type(tester, pl.addPrinterHost, '192.168.4.30');
      await type(tester, pl.addPrinterTokenOptional, 'moon-token');
      await tester.enterText(field(pl.editPrinterPowerWatts), '150');
      server.onPost(
        Endpoints.printers,
        (s) => s.reply(201, _created),
        data: {
          'name': 'Voron',
          'ip_address': '192.168.4.30',
          'auto_archive': true,
          'provider': 'klipper',
          'auth_token': 'moon-token',
          'power_watts': 150.0,
        },
      );
      await submit(tester);

      expect(log.statuses, [201]);
      expectSentAsRecorded('add_printer_klipper', writesOf(log.requests));
    });

    testWidgets('an OctoPrint sends its URL and no address', (tester) async {
      await pump(tester);
      await choose(tester, 'octoprint');
      await type(tester, pl.addPrinterName, 'Ender');
      await type(tester, pl.addPrinterOctoprintUrl, 'octopi.local');
      await type(tester, pl.addPrinterApiKey, 'octo-key');
      server.onPost(
        Endpoints.printers,
        (s) => s.reply(201, _created),
        data: {
          'name': 'Ender',
          'auto_archive': true,
          'provider': 'octoprint',
          'api_url': 'octopi.local',
          'auth_token': 'octo-key',
        },
      );
      await submit(tester);

      expect(log.statuses, [201]);
      expectSentAsRecorded('add_printer_octoprint', writesOf(log.requests));
    });

    testWidgets('PrusaLink keeps the user name in its options', (tester) async {
      await pump(tester);
      await choose(tester, 'prusalink');
      await type(tester, pl.addPrinterName, 'MK4');
      await type(tester, pl.addPrinterHost, '192.168.4.40');
      await type(tester, pl.addPrinterUsername, 'maker2');
      await type(tester, pl.addPrinterPassword, 'pw');
      server.onPost(
        Endpoints.printers,
        (s) => s.reply(201, _created),
        data: {
          'name': 'MK4',
          'ip_address': '192.168.4.40',
          'auto_archive': true,
          'provider': 'prusalink',
          'auth_token': 'pw',
          'provider_options': '{"username":"maker2"}',
        },
      );
      await submit(tester);
      expect(log.statuses, [201]);
    });

    testWidgets('a field of the provider left behind is not sent', (
      tester,
    ) async {
      await pump(tester);
      // A Klipper's host, URL, token and power typed, then the type changed to
      // an OctoPrint, whose form shows only a URL and a key.
      await choose(tester, 'klipper');
      await type(tester, pl.addPrinterHost, '192.168.1.50');
      await type(tester, pl.addPrinterApiUrl, 'http://192.168.1.50:7125');
      await type(tester, pl.addPrinterTokenOptional, 'moon-token');
      await tester.enterText(field(pl.editPrinterPowerWatts), '150');
      await choose(tester, 'octoprint');
      await type(tester, pl.addPrinterName, 'Ender');
      await type(tester, pl.addPrinterOctoprintUrl, 'octopi.local');
      await type(tester, pl.addPrinterApiKey, 'octo-key');
      server.onPost(
        Endpoints.printers,
        (s) => s.reply(201, _created),
        data: {
          'name': 'Ender',
          'auto_archive': true,
          'provider': 'octoprint',
          'api_url': 'octopi.local',
          'auth_token': 'octo-key',
          'power_watts': 150.0,
        },
      );
      await submit(tester);
      expect(log.statuses, [201]);
    });

    testWidgets('a Prusa Connect printer does not inherit a Klipper\'s URL', (
      tester,
    ) async {
      await pump(tester);
      await choose(tester, 'klipper');
      await type(tester, pl.addPrinterApiUrl, 'http://192.168.4.92:7125');
      await choose(tester, 'prusaconnect');
      await type(tester, pl.addPrinterName, 'Core');
      await type(tester, pl.addPrinterPrinterUuid, 'uuid-1');
      await type(tester, pl.addPrinterAccessToken, 'jwt');
      server.onPost(
        Endpoints.printers,
        (s) => s.reply(201, _created),
        data: {
          'name': 'Core',
          'ip_address': 'uuid-1',
          'auto_archive': true,
          'provider': 'prusaconnect',
          'auth_token': 'jwt',
        },
      );
      await submit(tester);
      expect(log.statuses, [201]);
    });

    testWidgets('what is missing stops in the form, before the server', (
      tester,
    ) async {
      await pump(tester);
      await choose(tester, 'octoprint');
      await type(tester, pl.addPrinterName, 'Ender');
      await submit(tester);
      expect(find.text(pl.addPrinterRequiredField), findsNWidgets(2));
      expect(log.requests, isEmpty);

      await choose(tester, 'prusaconnect');
      await type(tester, pl.addPrinterName, 'Core');
      await submit(tester);
      expect(find.text(pl.addPrinterRequiredField), findsNWidgets(2));
      expect(log.requests, isEmpty);
    });

    testWidgets('a key that is optional may stay empty', (tester) async {
      await pump(tester);
      await choose(tester, 'klipper');
      await type(tester, pl.addPrinterName, 'Voron');
      await type(tester, pl.addPrinterHost, 'voron.local');
      server.onPost(
        Endpoints.printers,
        (s) => s.reply(201, _created),
        data: {
          'name': 'Voron',
          'ip_address': 'voron.local',
          'auto_archive': true,
          'provider': 'klipper',
        },
      );
      await submit(tester);
      expect(log.statuses, [201]);
    });

    testWidgets('a power the server would refuse stops in the form', (
      tester,
    ) async {
      await pump(tester);
      await choose(tester, 'klipper');
      await type(tester, pl.addPrinterName, 'Voron');
      await type(tester, pl.addPrinterHost, 'voron.local');
      await tester.enterText(field(pl.editPrinterPowerWatts), '10001');
      await submit(tester);
      expect(find.text(pl.editPrinterPowerWattsInvalid), findsOneWidget);
      expect(log.requests, isEmpty);
    });
  });

  group('when the server refuses', () {
    Future<void> fillOctoprint(WidgetTester tester) async {
      await pump(tester);
      await choose(tester, 'octoprint');
      await type(tester, pl.addPrinterName, 'Ender');
      await type(tester, pl.addPrinterOctoprintUrl, 'octopi.local');
      await type(tester, pl.addPrinterApiKey, 'bad');
    }

    void refuse(Map<String, Object?> detail) => server.onPost(
      Endpoints.printers,
      (s) => s.reply(400, _refusal(detail)),
      data: {
        'name': 'Ender',
        'auto_archive': true,
        'provider': 'octoprint',
        'api_url': 'octopi.local',
        'auth_token': 'bad',
      },
    );

    testWidgets('an OctoPrint key it did not accept is named', (tester) async {
      await fillOctoprint(tester);
      refuse({'code': 'octoprint_api_key_invalid', 'message': 'x'});
      await submit(tester);
      expect(find.text(pl.addPrinterErrOctoprintKey), findsOneWidget);
    });

    testWidgets('a key without permissions lists them', (tester) async {
      await fillOctoprint(tester);
      refuse({
        'code': 'octoprint_permissions_missing',
        'message': 'x',
        'missing_permissions': ['CONTROL', 'FILES_UPLOAD'],
      });
      await submit(tester);
      expect(
        find.text(
          pl.addPrinterErrOctoprintPermissions('CONTROL, FILES_UPLOAD'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a printer it cannot reach is not blamed on an access code', (
      tester,
    ) async {
      await fillOctoprint(tester);
      refuse({'code': 'printer_connection_failed', 'message': 'x'});
      await submit(tester);
      expect(find.text(pl.addPrinterErrConnectionHttp), findsOneWidget);
      expect(find.text(pl.addPrinterErrConnection), findsNothing);
    });

    testWidgets('and the form can be sent again', (tester) async {
      await fillOctoprint(tester);
      refuse({'code': 'octoprint_api_key_invalid', 'message': 'x'});
      await submit(tester);
      expect(byLogId('add_printer.submit'), findsOneWidget);
    });
  });

  group('the form holds at larger text', () {
    for (final scale in [1.0, 1.5, 2.0]) {
      for (final id in ['klipper', 'octoprint', 'prusalink']) {
        testWidgets('$id at ${(scale * 100).round()}%', (tester) async {
          await pump(tester, textScale: scale);
          await choose(tester, id);
          expect(tester.takeException(), isNull);
          expect(byLogId('add_printer.submit'), findsOneWidget);
        });
      }
    }
  });
}

/// Answers a scan for each kind with the one machine that kind finds, and
/// remembers what was asked.
class _StubDiscovery extends DiscoveryRepository {
  _StubDiscovery(super.dio);

  static final started = <(DiscoveryKind, String)>[];

  @override
  Future<DiscoveryInfo> info() async =>
      const DiscoveryInfo(isDocker: false, subnets: ['192.168.1.0/24']);

  @override
  Future<ScanStatus> startScan(
    String subnet, {
    double timeout = 1.0,
    DiscoveryKind kind = DiscoveryKind.bambu,
  }) async {
    started.add((kind, subnet));
    return const ScanStatus(running: true, scanned: 0, total: 254);
  }

  @override
  Future<ScanStatus> scanStatus({
    DiscoveryKind kind = DiscoveryKind.bambu,
  }) async => const ScanStatus(running: false, scanned: 254, total: 254);

  @override
  Future<List<DiscoveredPrinter>> discoveredPrinters({
    DiscoveryKind kind = DiscoveryKind.bambu,
  }) async => switch (kind) {
    DiscoveryKind.moonraker => const [
      DiscoveredPrinter(
        serial: 'KLIPPER-192-168-1-30',
        name: 'Moonraker (192.168.1.30)',
        ipAddress: '192.168.1.30',
        apiUrl: 'http://192.168.1.30:7125',
      ),
    ],
    DiscoveryKind.octoprint => const [
      DiscoveredPrinter(
        serial: 'OCTOPRINT-192-168-1-31',
        name: 'OctoPrint instance on octopi',
        ipAddress: '192.168.1.31',
        apiUrl: 'http://192.168.1.31:5000',
      ),
    ],
    DiscoveryKind.bambu => const [],
  };
}
