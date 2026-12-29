import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/data/printer_commands_repository.dart';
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
import 'edit_printer_expect.dart';

const _diagnoseBody = {
  'ip_address': '192.168.4.21',
  'serial_number': '01P00A390800000',
};

/// A printer row; [serves] is whether this server sends the plate fields at all
/// (an older one sends none of the four keys, and drops them on a `PATCH`).
Printer _printer({
  bool serves = true,
  bool? policy,
  int? capacity,
  int? remaining,
  bool showCount = true,
}) => Printer.fromJson({
  'id': 1,
  'name': 'X1 Carbon',
  'model': 'X1C',
  'ip_address': '192.168.4.21',
  'serial_number': '01P00A390800000',
  'location': 'Workshop',
  'is_active': true,
  'auto_archive': true,
  'wear_cost_per_hour': 0.25,
  if (serves) ...{
    'require_plate_clear': policy,
    'plate_capacity': capacity,
    'plates_remaining': remaining,
    'plate_changer_show_count': showCount,
  },
});

/// The body the form sends for [_printer]: the plate fields are there only
/// when given, since a save sends a plate changer field only when it changed.
Map<String, Object?> _body({
  required Object? policy,
  Object? capacity = _absent,
  Object? showCount = _absent,
}) => {
  'name': 'X1 Carbon',
  'ip_address': '192.168.4.21',
  'auto_archive': true,
  'is_active': true,
  'model': 'X1C',
  'location': 'Workshop',
  'wear_cost_per_hour': 0.25,
  'require_plate_clear': policy,
  if (!identical(capacity, _absent)) 'plate_capacity': capacity,
  if (!identical(showCount, _absent)) 'plate_changer_show_count': showCount,
};

const _absent = Object();

void main() {
  late DioAdapter server;
  late RequestLog log;

  Future<void> pump(
    WidgetTester tester,
    Printer printer, {
    double textScale = 1,
    List<Override> extra = const [],
  }) async {
    usePhoneWindow(tester, dp: 3000);
    final dio = testDio();
    server = mockServer(dio);
    log = captureRequests(dio);
    await pumpPhone(
      tester,
      AddPrinterScreen(printer: printer),
      builder: textScaled(textScale),
      overrides: [
        noServerProfileOverride,
        printersRepositoryProvider.overrideWithValue(PrintersRepository(dio)),
        printerCommandsRepositoryProvider.overrideWithValue(
          PrinterCommandsRepository(dio),
        ),
        fixedDashboardOverride(),
        serverSettingsOverride(const {'currency': 'PLN'}),
        requirePlateClearProvider.overrideWithValue(
          const AsyncValue.data(true),
        ),
        ...extra,
      ],
    );
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text(pl.editPrinterSubmit));
    await tester.pumpAndSettle();
  }

  Map<String, dynamic>? patched() => log.requests
      .where((r) => r.method == 'PATCH')
      .map((r) => r.data as Map<String, dynamic>)
      .firstOrNull;

  Finder capacityField() =>
      find.widgetWithText(TextFormField, pl.editPrinterPlateCapacity);

  Future<void> choosePolicy(WidgetTester tester, String id) async {
    await tester.ensureVisible(byLogId('add_printer.plate_clear'));
    await tester.tap(byLogId('add_printer.plate_clear'));
    await tester.pumpAndSettle();
    await tester.tap(byLogId('add_printer.plate_clear.$id').last);
    await tester.pumpAndSettle();
  }

  group('a server that does not send the plate fields', () {
    testWidgets('shows none of them and sends none of them', (tester) async {
      await pump(tester, _printer(serves: false));

      expect(byLogId('add_printer.plate_clear'), findsNothing);
      expect(capacityField(), findsNothing);

      server
        ..onPost(
          Endpoints.printersDiagnostic,
          (s) => s.reply(200, {'overall': 'ok', 'checks': const []}),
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
      await save(tester);

      expect(log.statuses, [200, 200]);
      expect(patched()!.keys, isNot(contains('require_plate_clear')));
      expect(patched()!.keys, isNot(contains('plate_capacity')));
    });
  });

  testWidgets('a save leaves the detection camera alone (#3870)', (
    tester,
  ) async {
    await pump(
      tester,
      Printer.fromJson({
        'id': 1,
        'name': 'X1 Carbon',
        'ip_address': '192.168.4.21',
        'serial_number': '01P00A390800000',
        'detection_camera': 'birdseye',
        'detection_camera_at_print_start': true,
      }),
    );

    await save(tester);

    expect(patched(), isNot(contains('detection_camera')));
    expect(patched(), isNot(contains('detection_camera_at_print_start')));
  });

  group('plate-clear policy', () {
    testWidgets('"follow" names what the server setting is', (tester) async {
      await pump(tester, _printer());

      expect(find.text(pl.editPrinterPlateClearFollowOn), findsOneWidget);
    });

    for (final (id, wire) in [('on', true), ('off', false)]) {
      testWidgets('choosing $id sends $wire', (tester) async {
        await pump(tester, _printer());

        await choosePolicy(tester, id);
        expectPrinterSave(server, _body(policy: wire));
        await save(tester);

        expect(log.statuses, [200, 200]);
      });
    }

    testWidgets('going back to "follow" sends null, which clears it', (
      tester,
    ) async {
      await pump(tester, _printer(policy: false));

      await choosePolicy(tester, 'follow');
      expectPrinterSave(server, _body(policy: null));
      await save(tester);

      expect(log.statuses, [200, 200]);
      expect(patched()!['require_plate_clear'], isNull);
    });

    testWidgets('a stored override opens selected and is sent back as it was', (
      tester,
    ) async {
      await pump(tester, _printer(policy: true));
      expect(find.text(pl.editPrinterPlateClearOn), findsOneWidget);

      expectPrinterSave(server, _body(policy: true));
      await save(tester);

      expect(log.statuses, [200, 200]);
    });
  });

  group('plate changer capacity', () {
    testWidgets('the display switch appears only while a capacity is typed', (
      tester,
    ) async {
      await pump(tester, _printer());
      expect(byLogId('add_printer.plate_show_count'), findsNothing);

      await tester.enterText(capacityField(), '10');
      await tester.pump();
      expect(byLogId('add_printer.plate_show_count'), findsOneWidget);

      await tester.enterText(capacityField(), '');
      await tester.pump();
      expect(byLogId('add_printer.plate_show_count'), findsNothing);
    });

    testWidgets('a capacity and the display flag are saved as typed', (
      tester,
    ) async {
      await pump(tester, _printer());

      await tester.enterText(capacityField(), ' 10 ');
      await tester.pump();
      await tester.ensureVisible(byLogId('add_printer.plate_show_count'));
      await tester.tap(byLogId('add_printer.plate_show_count'));
      await tester.pump();
      expectPrinterSave(
        server,
        _body(policy: null, capacity: 10, showCount: false),
      );
      await save(tester);

      expect(log.statuses, [200, 200]);
      expectSentAsRecorded(
        'printer_plate_changer_save',
        writesOf(log.requests.where((r) => r.method == 'PATCH')),
      );
    });

    testWidgets('an emptied capacity is sent as null, which turns it off', (
      tester,
    ) async {
      await pump(tester, _printer(capacity: 10, remaining: 4));
      expect(
        tester.widget<TextFormField>(capacityField()).controller!.text,
        '10',
      );

      await tester.enterText(capacityField(), '');
      expectPrinterSave(server, _body(policy: null, capacity: null));
      await save(tester);

      expect(log.statuses, [200, 200]);
      expect(patched()!['plate_capacity'], isNull);
    });

    testWidgets('a save that leaves the changer alone sends none of its fields', (
      tester,
    ) async {
      // The server reads a capacity in the body as a reset when the count is
      // missing, so an unrelated save must not carry it (what the web does too).
      await pump(tester, _printer(capacity: 10, remaining: 4));

      expectPrinterSave(server, _body(policy: null));
      await save(tester);

      expect(log.statuses, [200, 200]);
      expect(patched()!.keys, isNot(contains('plate_capacity')));
      expect(patched()!.keys, isNot(contains('plate_changer_show_count')));
    });

    testWidgets('only the display flag changed sends only the flag', (
      tester,
    ) async {
      await pump(tester, _printer(capacity: 10, remaining: 4));

      await tester.ensureVisible(byLogId('add_printer.plate_show_count'));
      await tester.tap(byLogId('add_printer.plate_show_count'));
      await tester.pump();
      expectPrinterSave(server, _body(policy: null, showCount: false));
      await save(tester);

      expect(log.statuses, [200, 200]);
      expect(patched()!.keys, isNot(contains('plate_capacity')));
    });

    testWidgets('0 means no changer, as the web reads it', (tester) async {
      await pump(tester, _printer(capacity: 10, remaining: 4));

      await tester.enterText(capacityField(), '0');
      expectPrinterSave(server, _body(policy: null, capacity: null));
      await save(tester);

      expect(log.statuses, [200, 200]);
    });

    testWidgets('a capacity the server would refuse stops in the form', (
      tester,
    ) async {
      await pump(tester, _printer());

      for (final bad in ['abc', '-1', '1.5', '1000', '1e2', '0x10', '١٠']) {
        await tester.enterText(capacityField(), bad);
        await tester.tap(find.text(pl.editPrinterSubmit));
        await tester.pumpAndSettle();
        expect(
          find.text(pl.editPrinterPlateCapacityInvalid),
          findsOneWidget,
          reason: '"$bad"',
        );
      }
      expect(log.requests, isEmpty);
    });
  });

  group('refill', () {
    Future<void> tapRefill(WidgetTester tester) async {
      await tester.ensureVisible(byLogId('add_printer.plate_refill'));
      await tester.tap(byLogId('add_printer.plate_refill'));
      await tester.pumpAndSettle();
    }

    testWidgets('is offered only for a printer that has a capacity', (
      tester,
    ) async {
      await pump(tester, _printer());

      expect(byLogId('add_printer.plate_refill'), findsNothing);
    });

    testWidgets('is shut without printers:clear_plate', (tester) async {
      await pump(
        tester,
        _printer(capacity: 10, remaining: 7),
        extra: [
          currentUserOverride(
            const CurrentUser(id: 7, username: 'op', isAdmin: false),
          ),
        ],
      );
      await tester.ensureVisible(byLogId('add_printer.plate_refill'));

      expect(
        tester
            .widget<TextButton>(
              find.descendant(
                of: byLogId('add_printer.plate_refill'),
                matching: find.byType(TextButton),
              ),
            )
            .onPressed,
        isNull,
      );
    });

    testWidgets('asks first, and backing out sends nothing', (tester) async {
      await pump(tester, _printer(capacity: 10, remaining: 7));

      await tapRefill(tester);
      expect(find.text(pl.plateRefillTitle), findsOneWidget);
      await tester.tap(find.text(pl.cancel));
      await tester.pumpAndSettle();

      expect(log.requests, isEmpty);
    });

    testWidgets('confirmed, it resets the count and says so', (tester) async {
      await pump(tester, _printer(capacity: 10, remaining: 7));
      server.onPost(
        Endpoints.printerRefillPlates(1),
        (s) => s.reply(200, {'id': 1, 'plates_remaining': 10}),
      );

      await tapRefill(tester);
      await tester.tap(find.text(pl.plateRefillAction).last);
      await tester.pumpAndSettle();

      expect(log.statuses, [200]);
      expect(find.text(pl.plateRefilledSnack), findsOneWidget);
    });

    testWidgets('a refusal is worded, not swallowed', (tester) async {
      await pump(tester, _printer(capacity: 10, remaining: 7));
      server.onPost(
        Endpoints.printerRefillPlates(1),
        (s) => s.reply(400, {
          'detail': 'This printer has no plate changer capacity set',
        }),
      );

      await tapRefill(tester);
      await tester.tap(find.text(pl.plateRefillAction).last);
      await tester.pumpAndSettle();

      expect(log.statuses, [400]);
      expect(find.text(pl.plateRefilledSnack), findsNothing);
    });
  });

  group('at larger text', () {
    for (final scale in testTextScales) {
      testWidgets('the plate fields lay out and can be reached at $scale', (
        tester,
      ) async {
        // The widest case: a capacity typed (so the switch is there), and a saved
        // one (so the refill button is).
        await pump(
          tester,
          _printer(capacity: 10, remaining: 4),
          textScale: scale,
        );

        for (final id in [
          'add_printer.plate_clear',
          'add_printer.plate_show_count',
          'add_printer.plate_refill',
        ]) {
          await tester.ensureVisible(byLogId(id));
          await tester.pumpAndSettle();
          final box = tester.getSize(byLogId(id));
          expect(box.height, greaterThanOrEqualTo(40), reason: '$id at $scale');
        }
        expect(tester.takeException(), isNull);
      });
    }
  });
}
