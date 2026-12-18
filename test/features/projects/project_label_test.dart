import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/demo/demo_backend.dart';
import 'package:bambuddy_mobile/core/app_context.dart';
import 'package:app_util/app_util.dart';
import 'package:bambuddy_mobile/core/settings/label_print_prefs.dart';
import 'package:bambuddy_mobile/data/projects_repository.dart';
import 'package:bambuddy_mobile/data/server_label_printer_repository.dart';
import 'package:bambuddy_mobile/features/label_printer/label_printer_providers.dart';
import 'package:bambuddy_mobile/features/projects/project_detail_screen.dart';
import 'package:bambuddy_mobile/features/projects/project_label_sheet.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:material_ui/material_ui.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';

/// A project's bag label on the server's printer (#3612).
class _Prefs extends LabelPrintPrefsNotifier {
  _Prefs([this.initial = const LabelPrintPrefs()]);

  final LabelPrintPrefs initial;

  @override
  LabelPrintPrefs build() => initial;

  @override
  Future<void> set(LabelPrintPrefs prefs) async => state = prefs;
}

const _holds62 = {'label_printer_configured': true, 'label_printer_tape': '62'};

void main() {
  group('parseBagQuantity', () {
    test('empty prints none, a whole number in range prints it', () {
      expect(parseBagQuantity(''), (value: null, valid: true));
      expect(parseBagQuantity('  '), (value: null, valid: true));
      expect(parseBagQuantity(' 12 '), (value: 12, valid: true));
      expect(parseBagQuantity('100000'), (value: 100000, valid: true));
    });

    test('anything else is refused', () {
      for (final bad in ['0', '-3', '100001', '1.5', 'x']) {
        expect(parseBagQuantity(bad).valid, isFalse, reason: bad);
      }
    });
  });

  late RequestLog log;

  Future<void> openSheet(
    WidgetTester tester, {
    void Function(DioAdapter server)? routes,
    Map<String, dynamic> flags = _holds62,
    double scale = 1,
    LabelPrintPrefs prefs = const LabelPrintPrefs(),
  }) async {
    usePhoneWindow(tester, dp: 1400);
    final dio = testDio();
    final server = mockServer(dio);
    log = captureRequests(dio);
    routes?.call(server);
    await pumpPhone(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => const ProjectLabelSheet(projectId: 7),
            ),
            child: const Text('open'),
          ),
        ),
      ),
      builder: textScaled(scale),
      overrides: [
        fakeServerProfileOverride(),
        serverLabelPrinterRepositoryProvider.overrideWithValue(
          ServerLabelPrinterRepository(dio),
        ),
        serverLabelFlagsProvider.overrideWith((ref) async => flags),
        labelPrintPrefsProvider.overrideWith(() => _Prefs(prefs)),
      ],
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Finder field(String id) =>
      find.descendant(of: byLogId(id), matching: find.byType(TextField));

  bool canPrint(WidgetTester tester) =>
      tester
          .widget<ButtonStyleButton>(
            find.descendant(
              of: byLogId('project_label.print'),
              matching: find.bySubtype<ButtonStyleButton>(),
            ),
          )
          .onPressed !=
      null;

  testWidgets('prints the copies asked, with the bag\'s count and note', (
    tester,
  ) async {
    await openSheet(
      tester,
      routes: (s) => s
        ..onPost(
          Endpoints.projectLabelsPrint,
          (r) => r.reply(202, {'job_id': 'p1', 'total': 2}),
          data: Matchers.any,
        )
        ..onGet(
          Endpoints.labelPrintJob('p1'),
          (r) => r.reply(200, {'state': 'done', 'printed': 2, 'total': 2}),
        ),
    );
    await tester.enterText(field('project_label.quantity'), '12');
    await tester.enterText(field('project_label.note'), ' Order 1042 ');
    await tester.tap(byLogId('project_label.copies_up'));
    await tester.pump();
    await tester.ensureVisible(byLogId('project_label.print'));
    await tester.tap(byLogId('project_label.print'));
    await tester.pumpAndSettle();

    expect(byLogId('project_label.print'), findsNothing);
    expect(find.text(pl.labelJobPrinted(2)), findsOneWidget);
    expectSentAsRecorded('project_label_print', writesOf(log.requests));
  });

  testWidgets('a count the server would refuse blocks the print', (
    tester,
  ) async {
    await openSheet(tester);
    await tester.enterText(field('project_label.quantity'), '0');
    await tester.pump();

    expect(find.text(pl.projectLabelQuantityInvalid(100000)), findsOneWidget);
    expect(canPrint(tester), isFalse);

    await tester.enterText(field('project_label.quantity'), '');
    await tester.pump();
    expect(canPrint(tester), isTrue);
  });

  testWidgets('a refusal keeps what was typed', (tester) async {
    await openSheet(
      tester,
      routes: (s) => s.onPost(
        Endpoints.projectLabelsPrint,
        (r) => r.reply(400, {'detail': 'No label printer is set up'}),
        data: Matchers.any,
      ),
    );
    await tester.enterText(field('project_label.note'), 'bag 2 of 3');
    await tester.ensureVisible(byLogId('project_label.print'));
    await tester.tap(byLogId('project_label.print'));
    await tester.pumpAndSettle();

    expect(
      find.text(pl.labelJobError('No label printer is set up')),
      findsOneWidget,
    );
    expect(find.text('bag 2 of 3'), findsOneWidget);
    expect(canPrint(tester), isTrue);
  });

  testWidgets('opens on the printer\'s tape, not the one last saved to file', (
    tester,
  ) async {
    await openSheet(tester, prefs: const LabelPrintPrefs(rollTape: '50'));

    expect(find.text(pl.labelServerPrintNote), findsOneWidget);
    expect(canPrint(tester), isTrue);
  });

  testWidgets('a refusal that arrives after the sheet is closed is said', (
    tester,
  ) async {
    await openSheet(
      tester,
      routes: (s) => s.onPost(
        Endpoints.projectLabelsPrint,
        (r) =>
            r.reply(503, {'detail': 'Busy'}, delay: const Duration(seconds: 1)),
        data: Matchers.any,
      ),
    );
    await tester.ensureVisible(byLogId('project_label.print'));
    await tester.tap(byLogId('project_label.print'));
    await tester.pump();
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    // The sheet is gone before the server answers.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(seconds: 3));

    expect(find.text(pl.labelJobError('Busy')), findsOneWidget);
  });

  testWidgets('die-cut labels over the limit are not told to be shorter', (
    tester,
  ) async {
    await openSheet(
      tester,
      flags: {'label_printer_configured': true, 'label_printer_tape': '29x90'},
    );
    for (var i = 1; i < 45; i++) {
      await tester.tap(byLogId('project_label.copies_up'));
      await tester.pump();
    }

    expect(
      find.text(pl.labelServerPrintTooLongFixed(4050, 4000)),
      findsOneWidget,
    );
    expect(canPrint(tester), isFalse);
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('lays out at $scale', (tester) async {
      await openSheet(tester, scale: scale);

      expect(find.text(pl.projectLabelTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final (name, flags, offered) in [
    ('with a printer', _holds62, true),
    ('without one', {'label_printer_configured': false}, false),
    ('on an older server', <String, dynamic>{}, false),
  ]) {
    testWidgets('the project menu $name', (tester) async {
      final dio = Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
        ..httpClientAdapter = DemoHttpClientAdapter(
          DemoBackend.fresh().handle,
          latency: Duration.zero,
        );
      usePhoneWindow(tester, dp: 3000);
      await tester.pumpWidget(
        ProviderScope(
          retry: neverRetry,
          overrides: [
            projectsRepositoryProvider.overrideWithValue(
              ProjectsRepository(dio),
            ),
            fakeServerProfileOverride(),
            currentUserOverride(null),
            serverLabelFlagsProvider.overrideWith((ref) async => flags),
          ],
          child: plApp(const ProjectDetailScreen(projectId: 1)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(byLogId('project.overflow_menu'));
      await tester.pumpAndSettle();

      expect(
        byLogId('project.print_label'),
        offered ? findsOneWidget : findsNothing,
      );
      await tester.pumpWidget(const SizedBox());
    });
  }
}
