import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_location.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/features/locations/printer_locations_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:bambuddy_mobile/core/models/printer_create.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/add_printer_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';
import 'edit_printer_expect.dart';

const _failing = {
  'overall': 'problems',
  'checks': [
    {'id': 'port_mqtt', 'status': 'fail'},
  ],
};

/// What the check sends for [_printer]: no access code, since none was typed.
const _diagnoseBody = {
  'ip_address': '192.168.4.21',
  'serial_number': '01P00A390800000',
};

final _keyProfile = fakeServerProfileOverride(authMode: AuthMode.apiKey);

Printer _printer({
  bool servesWearCost = true,
  double? rate = 0.25,
  bool servesDispatch = false,
  int? priority,
  bool servesAbrasive = false,
  double? abrasive,
}) => Printer.fromJson({
  'id': 1,
  'name': 'X1 Carbon',
  'model': 'X1C',
  'ip_address': '192.168.4.21',
  'serial_number': '01P00A390800000',
  'location': 'Workshop',
  'is_active': true,
  'auto_archive': true,
  if (servesWearCost) 'wear_cost_per_hour': rate,
  if (servesAbrasive) 'abrasive_wear_cost_per_hour': abrasive,
  if (servesDispatch) 'dispatch_priority': priority,
});

void main() {
  group('wear rate as typed', () {
    test('a plain number and a comma decimal are both accepted', () {
      expect(rateIsValid('0.25'), isTrue);
      expect(rateIsValid(' 1,5 '), isTrue);
    });

    test('empty means off, and is allowed', () {
      expect(rateIsValid(''), isTrue);
      expect(rateIsValid('   '), isTrue);
    });

    test('odd input is refused before the server 422s it', () {
      expect(rateIsValid('abc'), isFalse);
      expect(rateIsValid('-1'), isFalse);
      expect(rateIsValid('100001'), isFalse);
      expect(rateIsValid('1.2.3'), isFalse);
      expect(rateIsValid('100000'), isTrue);
    });

    test('a stored rate goes back into the field without a trailing .0', () {
      expect(fmtRate(2), '2');
      expect(fmtRate(0.25), '0.25');
    });
  });

  group('Printer.servesWearCost', () {
    test('a null rate still says the server knows the field', () {
      final p = _printer(rate: null);
      expect(p.servesWearCost, isTrue);
      expect(p.wearCostPerHour, isNull);
    });

    test('an older server sends no key at all', () {
      expect(_printer(servesWearCost: false).servesWearCost, isFalse);
    });
  });

  group('Printer.servesAbrasiveWearCost', () {
    test('a null rate still says the server knows the field', () {
      final p = _printer(servesAbrasive: true);
      expect(p.servesAbrasiveWearCost, isTrue);
      expect(p.abrasiveWearCostPerHour, isNull);
    });

    test('an older server sends no key, a whole number still parses', () {
      expect(_printer().servesAbrasiveWearCost, isFalse);
      expect(
        _printer(servesAbrasive: true, abrasive: 2).abrasiveWearCostPerHour,
        2.0,
      );
    });
  });

  group('PrinterUpdate', () {
    PrinterUpdate update({
      String? accessCode,
      String? location,
      double? rate,
      bool send = true,
    }) => PrinterUpdate(
      name: 'X1',
      ipAddress: '10.0.0.2',
      autoArchive: true,
      isActive: false,
      accessCode: accessCode,
      location: location,
      wearCostPerHour: rate,
      served: send ? {PrinterKey.wearCostPerHour} : const {},
    );

    test('an untyped access code is left out, a typed one is sent', () {
      expect(update().toJson().containsKey('access_code'), isFalse);
      expect(update(accessCode: '1234').toJson()['access_code'], '1234');
    });

    test('an empty location clears it rather than keeping the old one', () {
      final json = update(location: '').toJson();
      expect(json.containsKey('location'), isTrue);
      expect(json['location'], isNull);
    });

    test('"not set" clears the model instead of keeping the old one', () {
      final json = update().toJson();
      expect(json.containsKey('model'), isTrue);
      expect(json['model'], isNull);
    });

    test('a zero or empty rate turns wear off, as the web sends it', () {
      expect(update(rate: 0).toJson()['wear_cost_per_hour'], isNull);
      expect(update().toJson()['wear_cost_per_hour'], isNull);
      expect(update(rate: 1.5).toJson()['wear_cost_per_hour'], 1.5);
    });

    test('the abrasive rate goes the way the normal one does (#3911)', () {
      PrinterUpdate abrasive(double? rate, {bool send = true}) => PrinterUpdate(
        name: 'X1',
        ipAddress: '10.0.0.2',
        autoArchive: true,
        isActive: true,
        location: null,
        abrasiveWearCostPerHour: rate,
        served: send ? {PrinterKey.abrasiveWearCostPerHour} : const {},
      );
      expect(abrasive(3).toJson()['abrasive_wear_cost_per_hour'], 3);
      expect(abrasive(0).toJson()['abrasive_wear_cost_per_hour'], isNull);
      expect(abrasive(null).toJson()['abrasive_wear_cost_per_hour'], isNull);
      expect(
        abrasive(3, send: false).toJson(),
        isNot(contains('abrasive_wear_cost_per_hour')),
      );
    });

    test('a server that does not know the rate is not sent one', () {
      expect(
        update(
          rate: 1.5,
          send: false,
        ).toJson().containsKey('wear_cost_per_hour'),
        isFalse,
      );
    });
  });

  group('edit form', () {
    late DioAdapter server;
    late RequestLog log;

    Future<void> pump(
      WidgetTester tester,
      Printer printer, {
      List<Override> extra = const [],
    }) async {
      usePhoneWindow(tester, dp: 2400);
      final dio = testDio();
      server = mockServer(dio);
      log = captureRequests(dio);
      await pumpPhone(
        tester,
        AddPrinterScreen(printer: printer),
        overrides: [
          ...extra,
          if (!extra.any((o) => o == _keyProfile)) noServerProfileOverride,
          printersRepositoryProvider.overrideWithValue(PrintersRepository(dio)),
          fixedDashboardOverride(),
          serverSettingsOverride(const {'currency': 'PLN'}),
        ],
      );
      await tester.pumpAndSettle();
    }

    Finder wearField() =>
        find.widgetWithText(TextFormField, pl.editPrinterWearCost('zł'));

    Map<String, dynamic>? patched() => log.requests
        .where((r) => r.method == 'PATCH')
        .map((r) => r.data as Map<String, dynamic>)
        .firstOrNull;

    testWidgets('the access code asks for a keyboard with letters, shown or '
        'hidden, and saves them as typed', (tester) async {
      await pump(tester, _printer());
      final field = find.widgetWithText(TextFormField, pl.addPrinterAccessCode);
      Object? keyboard() =>
          (tester.testTextInput.setClientArgs!['inputType'] as Map)['name'];

      await tester.tap(field);
      await tester.pump();
      expect(keyboard(), 'TextInputType.visiblePassword');

      await tester.tap(byLogId('add_printer.reveal_access_code'));
      await tester.pump();
      await tester.showKeyboard(field);
      expect(keyboard(), 'TextInputType.visiblePassword');

      // With a code typed the connection check carries it too.
      server
        ..onPost(
          Endpoints.printersDiagnostic,
          (s) => s.reply(200, {
            'overall': 'ok',
            'checks': [
              {'id': 'port_mqtt', 'status': 'pass'},
            ],
          }),
          data: {..._diagnoseBody, 'access_code': 'aB3dE9xZ'},
        )
        ..onPatch(
          Endpoints.printer(1),
          (s) => s.reply(200, {'id': 1, 'name': 'X1 Carbon'}),
          data: {
            'name': 'X1 Carbon',
            'ip_address': '192.168.4.21',
            'auto_archive': true,
            'is_active': true,
            'model': 'X1C',
            'location': 'Workshop',
            'access_code': 'aB3dE9xZ',
            'wear_cost_per_hour': 0.25,
          },
        );
      await tester.enterText(field, 'aB3dE9xZ');
      await tester.tap(find.text(pl.editPrinterSubmit));
      await tester.pumpAndSettle();

      expect(log.statuses, [200, 200]);
      expect(patched()!['access_code'], 'aB3dE9xZ');
    });

    testWidgets('opens filled in, and saves the rate the user typed', (
      tester,
    ) async {
      await pump(tester, _printer());
      expect(find.text(pl.editPrinterTitle), findsOneWidget);
      expect(find.text('0.25'), findsOneWidget);

      expectPrinterSave(server, {
        'name': 'X1 Carbon',
        'ip_address': '192.168.4.21',
        'auto_archive': true,
        'is_active': true,
        'model': 'X1C',
        'location': 'Workshop',
        'wear_cost_per_hour': 1.5,
      });
      await tester.enterText(wearField(), '1,5');
      await tester.tap(find.text(pl.editPrinterSubmit));
      await tester.pumpAndSettle();

      expect(patched()?['wear_cost_per_hour'], 1.5);
      expect(log.statuses, [200, 200]);
    });

    testWidgets('an older server gets no rate field and no rate sent', (
      tester,
    ) async {
      await pump(tester, _printer(servesWearCost: false));
      expect(wearField(), findsNothing);

      expectPrinterSave(server, {
        'name': 'X1 Carbon',
        'ip_address': '192.168.4.21',
        'auto_archive': true,
        'is_active': true,
        'model': 'X1C',
        'location': 'Workshop',
      });
      await tester.tap(find.text(pl.editPrinterSubmit));
      await tester.pumpAndSettle();

      // Both answered 200: the exact-body mock matched what went out.
      expect(log.statuses, [200, 200]);
      expect(patched()!.containsKey('wear_cost_per_hour'), isFalse);
    });

    Finder priorityField() =>
        find.widgetWithText(TextFormField, pl.editPrinterDispatchPriority);

    /// Answers the check and the save with the body the edit form should send
    /// for [_printer] once its priority is [priority].
    void expectSave({required Object? priority}) => expectPrinterSave(server, {
      'name': 'X1 Carbon',
      'ip_address': '192.168.4.21',
      'auto_archive': true,
      'is_active': true,
      'model': 'X1C',
      'location': 'Workshop',
      'wear_cost_per_hour': 0.25,
      'dispatch_priority': priority,
    });

    testWidgets('the priority opens filled in and the typed one is saved', (
      tester,
    ) async {
      await pump(tester, _printer(servesDispatch: true, priority: 2));
      expect(
        tester.widget<TextFormField>(priorityField()).controller!.text,
        '2',
      );

      expectSave(priority: 0);
      await tester.enterText(priorityField(), ' 0 ');
      await tester.tap(find.text(pl.editPrinterSubmit));
      await tester.pumpAndSettle();

      expect(log.statuses, [200, 200]);
      expectSentAsRecorded(
        'printer_dispatch_priority_save',
        writesOf(log.requests.where((r) => r.method == 'PATCH')),
      );
    });

    testWidgets('an emptied priority is sent as null, which clears it', (
      tester,
    ) async {
      await pump(tester, _printer(servesDispatch: true, priority: 2));

      expectSave(priority: null);
      await tester.enterText(priorityField(), '');
      await tester.tap(find.text(pl.editPrinterSubmit));
      await tester.pumpAndSettle();

      expect(log.statuses, [200, 200]);
      expect(patched()!['dispatch_priority'], isNull);
    });

    testWidgets('a priority the server would refuse stops in the form', (
      tester,
    ) async {
      await pump(tester, _printer(servesDispatch: true));

      for (final bad in ['abc', '-1', '1.5', '100001', '1e3', '0x10']) {
        await tester.enterText(priorityField(), bad);
        await tester.tap(find.text(pl.editPrinterSubmit));
        await tester.pumpAndSettle();
        expect(
          find.text(pl.editPrinterDispatchPriorityInvalid),
          findsOneWidget,
          reason: bad,
        );
      }
      expect(log.requests, isEmpty, reason: 'nothing left the form');
    });

    testWidgets('a server that does not know it gets no field and no key', (
      tester,
    ) async {
      await pump(tester, _printer());
      expect(priorityField(), findsNothing);

      // The mock matches the exact body, so one carrying the key would 404.
      expectPrinterSave(server, {
        'name': 'X1 Carbon',
        'ip_address': '192.168.4.21',
        'auto_archive': true,
        'is_active': true,
        'model': 'X1C',
        'location': 'Workshop',
        'wear_cost_per_hour': 0.25,
      });
      await tester.tap(find.text(pl.editPrinterSubmit));
      await tester.pumpAndSettle();

      expect(log.statuses, [200, 200]);
      expect(patched()!.containsKey('dispatch_priority'), isFalse);
    });

    testWidgets('a failed connection check asks before saving', (tester) async {
      await pump(tester, _printer());
      server
        ..onPost(
          Endpoints.printersDiagnostic,
          (s) => s.reply(200, _failing),
          data: _diagnoseBody,
        )
        ..onPatch(
          Endpoints.printer(1),
          (s) => s.reply(200, {'id': 1, 'name': 'X1 Carbon'}),
          data: {
            'name': 'X1 Carbon',
            'ip_address': '192.168.4.21',
            'auto_archive': true,
            'is_active': true,
            'model': 'X1C',
            'location': 'Workshop',
            'wear_cost_per_hour': 0.25,
          },
        );
      await tester.tap(find.text(pl.editPrinterSubmit));
      await tester.pumpAndSettle();

      expect(find.text(pl.editPrinterPreflightWarning), findsOneWidget);
      expect(patched(), isNull);

      await tester.tap(find.text(pl.editPrinterSaveAnyway));
      await tester.pumpAndSettle();
      expect(log.statuses, [200, 200]);
    });

    group('a printer that is not a Bambu', () {
      final klipper = Printer.fromJson({
        'id': 1,
        'name': 'Voron',
        'provider': 'klipper',
        'api_url': 'http://192.168.4.30:7125',
        'ip_address': '192.168.4.30',
        'serial_number': 'KLIPPER-192-168-4-30',
        'location': 'Workshop',
        'is_active': true,
        'auto_archive': true,
      });

      testWidgets('saves without the Bambu connection check', (tester) async {
        await pump(tester, klipper);
        server
          ..onPost(Endpoints.printersDiagnostic, (s) => s.reply(200, _failing))
          ..onPatch(
            Endpoints.printer(1),
            (s) => s.reply(200, {'id': 1, 'name': 'Voron'}),
          );
        await tester.tap(find.text(pl.editPrinterSubmit));
        await tester.pumpAndSettle();

        expect(find.text(pl.editPrinterPreflightWarning), findsNothing);
        expect(
          log.requests.where((r) => r.path == Endpoints.printersDiagnostic),
          isEmpty,
        );
        expect(patched(), isNotNull);
      });

      testWidgets('has no button for the Bambu diagnostic', (tester) async {
        await pump(tester, klipper);
        expect(find.text(pl.addPrinterDiagnostic), findsNothing);
      });

      testWidgets('a Bambu keeps it', (tester) async {
        await pump(tester, _printer());
        expect(find.text(pl.addPrinterDiagnostic), findsOneWidget);
      });
    });

    testWidgets('a refused save keeps the warning to retry from', (
      tester,
    ) async {
      await pump(tester, _printer());
      server
        ..onPost(
          Endpoints.printersDiagnostic,
          (s) => s.reply(200, _failing),
          data: _diagnoseBody,
        )
        ..onPatch(
          Endpoints.printer(1),
          (s) => s.reply(403, {'detail': 'Only an admin can do that.'}),
          data: {
            'name': 'X1 Carbon',
            'ip_address': '192.168.4.21',
            'auto_archive': true,
            'is_active': true,
            'model': 'X1C',
            'location': 'Workshop',
            'wear_cost_per_hour': 0.25,
          },
        );
      await tester.tap(find.text(pl.editPrinterSubmit));
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.editPrinterSaveAnyway));
      await tester.pumpAndSettle();

      expect(log.statuses, [200, 403]);
      expect(find.text(pl.editPrinterSaveAnyway), findsOneWidget);
    });

    testWidgets('save anyway still checks the fields edited meanwhile', (
      tester,
    ) async {
      await pump(tester, _printer());
      server.onPost(
        Endpoints.printersDiagnostic,
        (s) => s.reply(200, _failing),
        data: _diagnoseBody,
      );
      await tester.tap(find.text(pl.editPrinterSubmit));
      await tester.pumpAndSettle();
      await tester.enterText(wearField(), 'abc');
      await tester.tap(find.text(pl.editPrinterSaveAnyway));
      await tester.pumpAndSettle();

      expect(find.text(pl.editPrinterWearCostInvalid), findsOneWidget);
      expect(patched(), isNull);
    });

    group('location', () {
      List<Override> managed({bool apiKey = false}) => [
        if (apiKey) _keyProfile,
        printerLocationsSupportedProvider.overrideWithValue(
          const AsyncData(true),
        ),
        printerLocationsProvider.overrideWith(
          (ref) async => const [
            PrinterLocation(name: 'Workshop', printerCount: 1),
            PrinterLocation(name: 'Garage'),
          ],
        ),
      ];

      testWidgets('offers the managed ones, an empty one included', (
        tester,
      ) async {
        await pump(tester, _printer(), extra: managed());
        await tester.tap(byLogId('add_printer.location'));
        await tester.pumpAndSettle();

        expect(find.text('Garage'), findsWidgets);
        expect(byLogId('add_printer.manage_locations'), findsOneWidget);
      });

      testWidgets('a name typed in that is on no list is saved as typed', (
        tester,
      ) async {
        await pump(tester, _printer(), extra: managed());
        expectPrinterSave(server, {
          'name': 'X1 Carbon',
          'ip_address': '192.168.4.21',
          'auto_archive': true,
          'is_active': true,
          'model': 'X1C',
          'location': 'Attic',
          'wear_cost_per_hour': 0.25,
        });
        await tester.enterText(
          find.descendant(
            of: byLogId('add_printer.location'),
            matching: find.byType(TextField),
          ),
          'Attic',
        );
        await tester.tap(find.text(pl.editPrinterSubmit));
        await tester.pumpAndSettle();

        expect(log.statuses, [200, 200]);
      });

      testWidgets('an API key gets the names but not the way to manage them', (
        tester,
      ) async {
        await pump(tester, _printer(), extra: managed(apiKey: true));
        expect(byLogId('add_printer.manage_locations'), findsNothing);
      });
    });

    Finder abrasiveField() => find.widgetWithText(
      TextFormField,
      pl.editPrinterAbrasiveWearCost('zł'),
    );

    Map<String, dynamic> abrasiveBody(Object? abrasive) => {
      'name': 'X1 Carbon',
      'ip_address': '192.168.4.21',
      'auto_archive': true,
      'is_active': true,
      'model': 'X1C',
      'location': 'Workshop',
      'wear_cost_per_hour': 0.25,
      'abrasive_wear_cost_per_hour': abrasive,
    };

    testWidgets(
      'the abrasive rate opens filled in and the typed one is saved',
      (tester) async {
        await pump(tester, _printer(servesAbrasive: true, abrasive: 0.5));
        expect(find.text('0.5'), findsOneWidget);

        expectPrinterSave(server, abrasiveBody(1.75));
        await tester.enterText(abrasiveField(), '1,75');
        await tester.tap(find.text(pl.editPrinterSubmit));
        await tester.pumpAndSettle();

        expect(patched()?['abrasive_wear_cost_per_hour'], 1.75);
        expect(log.statuses, [200, 200]);
      },
    );

    testWidgets('emptying the abrasive rate sends null, so it clears', (
      tester,
    ) async {
      await pump(tester, _printer(servesAbrasive: true, abrasive: 0.5));

      expectPrinterSave(server, abrasiveBody(null));
      await tester.enterText(abrasiveField(), '');
      await tester.tap(find.text(pl.editPrinterSubmit));
      await tester.pumpAndSettle();

      expect(patched()!.containsKey('abrasive_wear_cost_per_hour'), isTrue);
      expect(patched()!['abrasive_wear_cost_per_hour'], isNull);
      expect(log.statuses, [200, 200]);
    });

    testWidgets('an older server gets no abrasive field and none sent', (
      tester,
    ) async {
      await pump(tester, _printer());
      expect(abrasiveField(), findsNothing);

      expectPrinterSave(server, {
        'name': 'X1 Carbon',
        'ip_address': '192.168.4.21',
        'auto_archive': true,
        'is_active': true,
        'model': 'X1C',
        'location': 'Workshop',
        'wear_cost_per_hour': 0.25,
      });
      await tester.tap(find.text(pl.editPrinterSubmit));
      await tester.pumpAndSettle();

      expect(log.statuses, [200, 200]);
      expect(patched()!.containsKey('abrasive_wear_cost_per_hour'), isFalse);
    });

    testWidgets(
      'an empty abrasive field hints at the normal rate it falls to',
      (tester) async {
        await pump(tester, _printer(servesAbrasive: true));
        await tester.tap(abrasiveField());
        await tester.pumpAndSettle();
        // The value in the wear field, and the hint in this one.
        expect(find.text('0.25'), findsNWidgets(2));

        await tester.enterText(wearField(), '4');
        await tester.pumpAndSettle();
        await tester.tap(abrasiveField());
        await tester.pumpAndSettle();
        expect(find.text('0.25'), findsNothing);
        expect(find.text('4'), findsNWidgets(2));
      },
    );

    testWidgets('an abrasive rate the server would refuse stays in the form', (
      tester,
    ) async {
      await pump(tester, _printer(servesAbrasive: true));
      await tester.enterText(abrasiveField(), '100001');
      await tester.tap(find.text(pl.editPrinterSubmit));
      await tester.pumpAndSettle();

      expect(find.text(pl.editPrinterWearCostInvalid), findsOneWidget);
      expect(log.requests, isEmpty);
    });

    testWidgets('a rate the server would refuse is stopped in the form', (
      tester,
    ) async {
      await pump(tester, _printer());
      await tester.enterText(wearField(), '-3');
      await tester.tap(find.text(pl.editPrinterSubmit));
      await tester.pumpAndSettle();

      expect(find.text(pl.editPrinterWearCostInvalid), findsOneWidget);
      expect(log.requests, isEmpty);
    });
  });
}
