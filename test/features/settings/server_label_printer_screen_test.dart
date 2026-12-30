import 'dart:async';

import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/data/server_label_printer_repository.dart';
import 'package:bambuddy_mobile/data/server_settings_repository.dart';
import 'package:bambuddy_mobile/features/settings/server_label_printer_screen.dart';
import 'package:bambuddy_mobile/features/settings/server_settings_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:material_ui/material_ui.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';

/// Settings → label printer on the server (#3612), as a user walks it.
void main() {
  late DioAdapter server;
  late RequestLog log;

  const stored = {
    'label_printer_type': '',
    'label_printer_host': '',
    'label_printer_model': 'QL-820NWB',
    'label_printer_tape': '50',
  };
  const setUpPrinter = {
    'label_printer_type': 'brother_ql',
    'label_printer_host': '192.168.1.50',
    'label_printer_model': 'QL-820NWB',
    'label_printer_tape': '62',
  };

  Finder field(String id) =>
      find.descendant(of: byLogId(id), matching: find.byType(TextField));

  bool enabled<T extends ButtonStyleButton>(WidgetTester tester, String id) =>
      tester
          .widget<T>(find.descendant(of: byLogId(id), matching: find.byType(T)))
          .onPressed !=
      null;

  Future<void> pump(
    WidgetTester tester, {
    Map<String, Object?> settings = setUpPrinter,
    void Function(DioAdapter server)? routes,
    Widget screen = const ServerLabelPrinterScreen(),
    AuthMode authMode = AuthMode.none,
    double textScale = 1,
    List<Override> extra = const [],
  }) async {
    usePhoneWindow(tester, dp: 2000);
    final dio = testDio();
    server = mockServer(dio);
    log = captureRequests(dio);
    server.onGet(Endpoints.appSettings, (s) => s.reply(200, settings));
    routes?.call(server);
    await pumpPhone(
      tester,
      screen,
      builder: textScaled(textScale),
      overrides: [
        fakeServerProfileOverride(authMode: authMode),
        serverSettingsRepositoryProvider.overrideWithValue(
          ServerSettingsRepository(dio),
        ),
        serverLabelPrinterRepositoryProvider.overrideWithValue(
          ServerLabelPrinterRepository(dio),
        ),
        ...extra,
      ],
    );
    await tester.pumpAndSettle();
  }

  Future<void> pick(WidgetTester tester, String id, String entry) async {
    await tester.tap(byLogId(id));
    await tester.pumpAndSettle();
    await tester.tap(find.text(entry).last);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String id) async {
    await tester.ensureVisible(byLogId(id));
    await tester.tap(byLogId(id));
    await tester.pumpAndSettle();
  }

  const wanted = {
    'label_printer_type': 'brother_ql',
    'label_printer_host': '10.0.0.9',
    'label_printer_tape': '29x90',
  };

  testWidgets('setting up a printer writes only what changed', (tester) async {
    await pump(
      tester,
      settings: stored,
      routes: (s) => s.onPut(
        Endpoints.appSettingsUpdate,
        (r) => r.reply(200, {...stored, ...wanted}),
        data: wanted,
      ),
    );
    // Off: nothing to type into and nothing to save.
    expect(
      tester.widget<TextField>(field('server_label_printer.host')).enabled,
      isFalse,
    );
    expect(enabled<FilledButton>(tester, 'server_label_printer.save'), isFalse);

    await pick(
      tester,
      'server_label_printer.type',
      pl.serverLabelPrinterBrotherQl,
    );
    await tester.enterText(field('server_label_printer.host'), ' 10.0.0.9 ');
    await pick(tester, 'server_label_printer.tape', '29 × 90 mm (DK-11201)');
    await tap(tester, 'server_label_printer.save');

    expect(find.text(pl.serverLabelPrinterSaved), findsOneWidget);
    expect(enabled<FilledButton>(tester, 'server_label_printer.save'), isFalse);
    expectSentAsRecorded('server_label_printer_save', writesOf(log.requests));
  });

  testWidgets('the test print sends what is on screen and says what the '
      'printer holds', (tester) async {
    await pump(
      tester,
      routes: (s) => s.onPost(
        Endpoints.labelPrinterTest,
        (r) => r.reply(200, {
          'status': {
            'media_width_mm': 62,
            'media_type': 'continuous',
            'errors': <String>[],
          },
        }),
        data: Matchers.any,
      ),
    );
    await tester.enterText(field('server_label_printer.host'), '192.168.1.77');
    await tap(tester, 'server_label_printer.test');

    expect(
      find.text(pl.serverLabelPrinterTestAnswered(62, 'continuous')),
      findsOneWidget,
    );
    expectSentAsRecorded('server_label_printer_test', writesOf(log.requests));

    // The answer was about the old address.
    await tester.enterText(field('server_label_printer.host'), '1.2.3.4');
    await tester.pumpAndSettle();
    expect(
      find.text(pl.serverLabelPrinterTestAnswered(62, 'continuous')),
      findsNothing,
    );
  });

  testWidgets('a printer that is not reached is said in the server\'s words', (
    tester,
  ) async {
    await pump(
      tester,
      routes: (s) => s.onPost(
        Endpoints.labelPrinterTest,
        (r) => r.reply(502, {'detail': 'Label printer not reachable at x'}),
        data: Matchers.any,
      ),
    );
    await tap(tester, 'server_label_printer.test');

    expect(find.text('Label printer not reachable at x'), findsWidgets);
    expect(
      enabled<OutlinedButton>(tester, 'server_label_printer.test'),
      isTrue,
    );
  });

  testWidgets('what the printer itself reports is shown as a fault', (
    tester,
  ) async {
    await pump(
      tester,
      routes: (s) => s.onPost(
        Endpoints.labelPrinterTest,
        (r) => r.reply(200, {
          'status': {
            'media_width_mm': 62,
            'errors': ['cover open'],
          },
        }),
        data: Matchers.any,
      ),
    );
    await tap(tester, 'server_label_printer.test');

    expect(
      find.text(pl.serverLabelPrinterTestErrors('cover open')),
      findsOneWidget,
    );
  });

  testWidgets('a refused address stays on screen with the reason', (
    tester,
  ) async {
    await pump(
      tester,
      routes: (s) => s.onPut(
        Endpoints.appSettingsUpdate,
        (r) => r.reply(422, {'detail': 'That address is not allowed'}),
        data: Matchers.any,
      ),
    );
    await tester.enterText(field('server_label_printer.host'), '8.8.8.8');
    await tester.pumpAndSettle();
    await tap(tester, 'server_label_printer.save');

    expect(find.text('That address is not allowed'), findsWidgets);
    expect(enabled<FilledButton>(tester, 'server_label_printer.save'), isTrue);
    expect(find.text('8.8.8.8'), findsOneWidget);
  });

  testWidgets('a 400 says what is wrong too', (tester) async {
    await pump(
      tester,
      routes: (s) => s.onPut(
        Endpoints.appSettingsUpdate,
        (r) => r.reply(400, {'detail': 'The saved settings are not valid'}),
        data: Matchers.any,
      ),
    );
    await tester.enterText(field('server_label_printer.host'), 'a.local');
    await tester.pumpAndSettle();
    await tap(tester, 'server_label_printer.save');

    expect(find.text('The saved settings are not valid'), findsWidgets);
  });

  testWidgets('settings read again reach an untouched form only', (
    tester,
  ) async {
    await pump(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ServerLabelPrinterScreen)),
    );
    final notifier = container.read(serverSettingsProvider.notifier);

    notifier.adopt({
      ...setUpPrinter,
      'label_printer_host': 'new.local',
    }, from: container.read(serverSettingsRepositoryProvider));
    await tester.pumpAndSettle();
    expect(find.text('new.local'), findsOneWidget);

    await tester.enterText(field('server_label_printer.host'), 'typed.local');
    await tester.pumpAndSettle();
    notifier.adopt({
      ...setUpPrinter,
      'label_printer_host': 'other.local',
    }, from: container.read(serverSettingsRepositoryProvider));
    await tester.pumpAndSettle();
    expect(find.text('typed.local'), findsOneWidget);
  });

  testWidgets('a refused test print locks the form', (tester) async {
    await pump(
      tester,
      authMode: AuthMode.jwt,
      extra: [currentUserOverride(null)],
      routes: (s) => s.onPost(
        Endpoints.labelPrinterTest,
        (r) => r.reply(403, {'detail': 'Forbidden'}),
        data: Matchers.any,
      ),
    );
    expect(find.text(pl.queueSettingsReadOnlyPermission), findsNothing);

    await tap(tester, 'server_label_printer.test');

    expect(find.text(pl.queueSettingsReadOnlyPermission), findsOneWidget);
    expect(
      enabled<OutlinedButton>(tester, 'server_label_printer.test'),
      isFalse,
    );
  });

  testWidgets('a test print refused after leaving still locks the form', (
    tester,
  ) async {
    await pump(
      tester,
      authMode: AuthMode.jwt,
      extra: [currentUserOverride(null)],
      routes: (s) => s.onPost(
        Endpoints.labelPrinterTest,
        (r) => r.reply(403, {
          'detail': 'Forbidden',
        }, delay: const Duration(seconds: 2)),
        data: Matchers.any,
      ),
    );
    await tester.ensureVisible(byLogId('server_label_printer.test'));
    await tester.tap(byLogId('server_label_printer.test'));
    await tester.pump();
    final navigator = Navigator.of(
      tester.element(find.byType(ServerLabelPrinterScreen)),
    );
    Future<void> show(Widget page) async {
      unawaited(
        navigator.pushReplacement(MaterialPageRoute(builder: (_) => page)),
      );
      await tester.pumpAndSettle();
    }

    await show(const Scaffold());
    await tester.pump(const Duration(seconds: 3));
    await show(const ServerLabelPrinterScreen());

    expect(find.text(pl.queueSettingsReadOnlyPermission), findsOneWidget);
  });

  testWidgets('saving clears what a failed test said', (tester) async {
    await pump(
      tester,
      routes: (s) => s
        ..onPost(
          Endpoints.labelPrinterTest,
          (r) => r.reply(502, {'detail': 'Label printer not reachable'}),
          data: Matchers.any,
        )
        ..onPut(
          Endpoints.appSettingsUpdate,
          (r) => r.reply(200, {
            ...setUpPrinter,
            'label_printer_host': 'off.local',
          }),
          data: Matchers.any,
        ),
    );
    await tester.enterText(field('server_label_printer.host'), ' off.local ');
    await tester.pumpAndSettle();
    await tap(tester, 'server_label_printer.test');
    expect(find.text('Label printer not reachable'), findsWidgets);
    // The snack goes by itself.
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    await tap(tester, 'server_label_printer.save');

    expect(find.text('Label printer not reachable'), findsNothing);
    // As the server stored it.
    expect(find.text('off.local'), findsOneWidget);
  });

  testWidgets('leaving while the save is out still saves', (tester) async {
    await pump(
      tester,
      screen: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const ServerLabelPrinterScreen(),
            ),
          ),
          child: const Text('open'),
        ),
      ),
      routes: (s) => s.onPut(
        Endpoints.appSettingsUpdate,
        (r) => r.reply(200, setUpPrinter, delay: const Duration(seconds: 1)),
        data: Matchers.any,
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(field('server_label_printer.host'), '10.0.0.1');
    await tester.pumpAndSettle();
    await tester.tap(byLogId('server_label_printer.save'));
    await tester.pump();
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(tester.takeException(), isNull);
    expect(writesOf(log.requests), hasLength(1));
  });

  testWidgets('an API key reads and cannot write', (tester) async {
    await pump(tester, authMode: AuthMode.apiKey);

    expect(find.text(pl.queueSettingsReadOnlyApiKey), findsOneWidget);
    expect(
      tester.widget<TextField>(field('server_label_printer.host')).enabled,
      isFalse,
    );
    expect(
      enabled<OutlinedButton>(tester, 'server_label_printer.test'),
      isFalse,
    );
    expect(enabled<FilledButton>(tester, 'server_label_printer.save'), isFalse);
    expect(writesOf(log.requests), isEmpty);
  });

  testWidgets('an older server has no tile and no form', (tester) async {
    await pump(
      tester,
      settings: const {},
      screen: const ServerSettingsScreen(),
    );
    expect(byLogId('server_settings.label_printer'), findsNothing);

    await pump(tester, settings: const {'currency': 'EUR'});
    expect(find.text(pl.queueSettingsUnavailable), findsOneWidget);
    expect(byLogId('server_label_printer.save'), findsNothing);
  });

  testWidgets('a server with the feature offers the tile', (tester) async {
    await pump(tester, screen: const ServerSettingsScreen());

    expect(byLogId('server_settings.label_printer'), findsOneWidget);
  });

  for (final scale in testTextScales) {
    testWidgets('lays out at $scale', (tester) async {
      await pump(tester, textScale: scale);

      expect(byLogId('server_label_printer.save'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
