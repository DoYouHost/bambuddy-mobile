import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/add_printer_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';

const _options = '{"prusalink_api_mode":"legacy","username":"maker"}';

Printer _printer({
  String provider = 'prusalink',
  String? apiUrl = 'http://192.168.4.40',
  String? options = _options,
  String ip = '192.168.4.40',
  bool servesPower = false,
  double? power,
}) => Printer.fromJson({
  'id': 1,
  'name': 'MK4',
  'provider': provider,
  'ip_address': ip,
  'api_url': apiUrl,
  'provider_options': options,
  'serial_number': 'PRUSALINK-192-168-4-40',
  'location': 'Workshop',
  'is_active': true,
  'auto_archive': true,
  if (servesPower) 'power_watts': power,
});

/// What an edit that changes nothing sends: the keys every printer's form sends.
Map<String, Object?> _body({
  String ip = '192.168.4.40',
  bool withIp = true,
  Map<String, Object?> more = const {},
}) => {
  'name': 'MK4',
  if (withIp) 'ip_address': ip,
  'auto_archive': true,
  'is_active': true,
  'model': null,
  'location': 'Workshop',
  ...more,
};

void main() {
  late DioAdapter server;
  late RequestLog log;

  Future<void> pump(WidgetTester tester, Printer printer) async {
    usePhoneWindow(tester, dp: 3000);
    final dio = testDio();
    server = mockServer(dio);
    log = captureRequests(dio);
    await pumpPhone(
      tester,
      AddPrinterScreen(printer: printer),
      overrides: [
        noServerProfileOverride,
        printersRepositoryProvider.overrideWithValue(PrintersRepository(dio)),
        fixedDashboardOverride(),
        serverSettingsOverride(const {'currency': 'PLN'}),
      ],
    );
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> type(WidgetTester tester, String label, String text) async {
    await tester.ensureVisible(field(label));
    await tester.enterText(field(label), text);
  }

  /// Saves, answering the PATCH only when its body is exactly [body].
  Future<void> save(WidgetTester tester, Map<String, Object?> body) async {
    server.onPatch(
      Endpoints.printer(1),
      (s) => s.reply(200, {'id': 1, 'name': 'MK4'}),
      data: body,
    );
    await tester.ensureVisible(find.text(pl.editPrinterSubmit));
    await tester.tap(find.text(pl.editPrinterSubmit));
    await tester.pumpAndSettle();
  }

  group('a PrusaLink, a Klipper, an OctoPrint', () {
    testWidgets('an edit that leaves the provider fields alone sends none', (
      tester,
    ) async {
      await pump(tester, _printer());
      await save(tester, _body());
      expect(log.statuses, [200]);
      expect(log.calls, ['PATCH /api/v1/printers/1']);
    });

    testWidgets('the user name opens filled in, the password empty', (
      tester,
    ) async {
      await pump(tester, _printer());
      expect(
        tester
            .widget<TextFormField>(field(pl.addPrinterUsername))
            .controller!
            .text,
        'maker',
      );
      expect(
        tester
            .widget<TextFormField>(field(pl.addPrinterPassword))
            .controller!
            .text,
        isEmpty,
      );
      expect(find.text(pl.editPrinterAccessCodeKeep), findsOneWidget);
    });

    testWidgets('a new user name keeps the other options as they were', (
      tester,
    ) async {
      await pump(tester, _printer());
      await type(tester, pl.addPrinterUsername, 'op');
      await save(
        tester,
        _body(
          more: {
            'provider_options':
                '{"prusalink_api_mode":"legacy","username":"op"}',
          },
        ),
      );
      expect(log.statuses, [200]);
      expectSentAsRecorded('edit_printer_prusalink', writesOf(log.requests));
    });

    testWidgets('options that are not JSON are never overwritten', (
      tester,
    ) async {
      await pump(tester, _printer(options: 'legacy-text'));
      await type(tester, pl.addPrinterUsername, 'op');
      await save(tester, _body());
      expect(log.statuses, [200]);
    });

    testWidgets('a typed password is sent', (tester) async {
      await pump(tester, _printer());
      await type(tester, pl.addPrinterPassword, 'new-pw');
      await save(tester, _body(more: {'auth_token': 'new-pw'}));
      expect(log.statuses, [200]);
    });

    testWidgets('a changed API URL is sent, an unchanged one is not', (
      tester,
    ) async {
      await pump(tester, _printer());
      await type(tester, pl.addPrinterApiUrl, 'http://192.168.4.40:8080');
      await save(tester, _body(more: {'api_url': 'http://192.168.4.40:8080'}));
      expect(log.statuses, [200]);
    });

    testWidgets('emptying the optional URL sends null: the server falls back', (
      tester,
    ) async {
      // A Klipper behind a proxy, put back to the default: the server reads a
      // null `api_url` as `http://<ip>:7125` when it connects.
      await pump(
        tester,
        _printer(
          provider: 'klipper',
          apiUrl: 'https://voron.lan/moonraker',
          options: null,
        ),
      );
      await type(tester, pl.addPrinterApiUrl, '');
      await save(tester, _body(more: {'api_url': null}));
      expect(log.statuses, [200]);
    });

    testWidgets('an URL that was empty and stays empty sends nothing', (
      tester,
    ) async {
      await pump(
        tester,
        _printer(provider: 'klipper', apiUrl: null, options: null),
      );
      await save(tester, _body());
      expect(log.statuses, [200]);
    });

    testWidgets('a new address alone lets the server move the URL with it', (
      tester,
    ) async {
      await pump(tester, _printer());
      await type(tester, pl.addPrinterHost, '192.168.4.41');
      await save(tester, _body(ip: '192.168.4.41'));
      expect(log.statuses, [200]);
      expect((log.requests.single.data as Map).containsKey('api_url'), isFalse);
    });

    testWidgets('an address cannot be emptied', (tester) async {
      await pump(tester, _printer());
      await type(tester, pl.addPrinterHost, '');
      await tester.ensureVisible(find.text(pl.editPrinterSubmit));
      await tester.tap(find.text(pl.editPrinterSubmit));
      await tester.pumpAndSettle();
      expect(find.text(pl.addPrinterRequiredField), findsOneWidget);
      expect(log.requests, isEmpty);
    });

    testWidgets('an OctoPrint is edited by its URL and sends no address', (
      tester,
    ) async {
      await pump(
        tester,
        _printer(
          provider: 'octoprint',
          apiUrl: 'http://octopi.local',
          options: null,
        ),
      );
      expect(field(pl.addPrinterHost), findsNothing);
      await type(tester, pl.addPrinterOctoprintUrl, 'http://octopi2.local');
      await save(
        tester,
        _body(withIp: false, more: {'api_url': 'http://octopi2.local'}),
      );
      expect(log.statuses, [200]);
    });

    testWidgets('a Klipper has no username field', (tester) async {
      await pump(tester, _printer(provider: 'klipper', options: null));
      expect(field(pl.addPrinterUsername), findsNothing);
      expect(field(pl.addPrinterTokenOptional), findsOneWidget);
    });

    testWidgets('a provider this build has no form for keeps the basics', (
      tester,
    ) async {
      await pump(tester, _printer(provider: 'creality_cloud', options: null));
      expect(field(pl.addPrinterApiKey), findsNothing);
      expect(field(pl.addPrinterTokenOptional), findsNothing);
      expect(field(pl.addPrinterUsername), findsNothing);
      await save(tester, _body());
      expect(log.statuses, [200]);
    });
  });

  group('the power field', () {
    testWidgets('a server that does not send it gets no field and no key', (
      tester,
    ) async {
      await pump(tester, _printer());
      expect(field(pl.editPrinterPowerWatts), findsNothing);
      await save(tester, _body());
      expect(log.statuses, [200]);
    });

    testWidgets('opens filled in and saves what was typed', (tester) async {
      await pump(tester, _printer(servesPower: true, power: 120));
      expect(
        tester
            .widget<TextFormField>(field(pl.editPrinterPowerWatts))
            .controller!
            .text,
        '120',
      );
      await type(tester, pl.editPrinterPowerWatts, '95,5');
      await save(tester, _body(more: {'power_watts': 95.5}));
      expect(log.statuses, [200]);
    });

    testWidgets('an emptied field clears it', (tester) async {
      await pump(tester, _printer(servesPower: true, power: 120));
      await type(tester, pl.editPrinterPowerWatts, '');
      await save(tester, _body(more: {'power_watts': null}));
      expect(log.statuses, [200]);
    });
  });
}
