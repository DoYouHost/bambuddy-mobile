import 'package:bambuddy_mobile/core/models/maintenance.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/data/maintenance_repository.dart';
import 'package:bambuddy_mobile/features/maintenance/maintenance_format.dart';
import 'package:bambuddy_mobile/features/maintenance/maintenance_screen.dart';
import 'package:bambuddy_mobile/features/maintenance/maintenance_settings.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';

/// A task as the status list sends it, [left] in its own unit (negative once
/// overdue). On every other unit the server leaves 0 hours until due and still
/// counts the hours run since the reset.
Map<String, Object?> _task(
  int id,
  String unit, {
  required double left,
  double every = 100,
  int type = 1,
  bool warning = false,
}) {
  final counted = unit == 'prints' || unit == 'grams';
  return {
    'id': id,
    'printer_id': 1,
    'maintenance_type_id': type,
    'maintenance_type_name': 'Task $id',
    'interval_hours': every,
    'interval_type': unit,
    'hours_since_maintenance': unit == 'hours' ? every - left : 61.5,
    'hours_until_due': unit == 'hours' ? left : 0,
    'days_since_maintenance': unit == 'days' ? every - left : null,
    'days_until_due': unit == 'days' ? left : null,
    'count_since_maintenance': counted ? every - left : null,
    'count_until_due': counted ? left : null,
    'is_due': left <= 0,
    'is_warning': warning,
  };
}

MaintenanceStatus _status(
  String unit, {
  required double left,
  double every = 100,
}) => MaintenanceStatus.fromJson(_task(1, unit, left: left, every: every));

void main() {
  group('MaintenanceStatus', () {
    test('what is left and the progress come from the unit of the task', () {
      for (final unit in ['hours', 'days', 'prints', 'grams']) {
        final item = _status(unit, left: 25);
        expect(item.remaining, 25, reason: unit);
        expect(item.progress, 0.75, reason: unit);
      }
    });

    test('progress stays within 0..1, and an interval of 0 is none', () {
      expect(_status('grams', left: -500).progress, 1);
      expect(_status('prints', left: 200).progress, 0);
      expect(_status('days', left: 1, every: 0).progress, 0);
    });

    test('a count the server left out reads as nothing done', () {
      final item = MaintenanceStatus.fromJson({
        'id': 1,
        'printer_id': 1,
        'maintenance_type_id': 1,
        'maintenance_type_name': 'T',
        'interval_hours': 50,
        'interval_type': 'prints',
      });
      expect((item.remaining, item.progress), (0, 0));
      expect(item.servesCounts, isFalse);
    });

    test('an unknown or missing unit reads as print hours', () {
      for (final wire in [null, '', 'weeks', 'Prints']) {
        expect(
          MaintenanceInterval.of(wire),
          MaintenanceInterval.hours,
          reason: '$wire',
        );
      }
    });

    test('ordered as the web orders them: due, warning, then task type', () {
      final items =
          [
              _task(1, 'hours', left: 90, type: 1),
              _task(2, 'prints', left: 5, type: 9, warning: true),
              _task(3, 'grams', left: -1, type: 7),
              _task(4, 'days', left: 40, type: 0),
              _task(5, 'hours', left: -3, type: 2),
            ].map(MaintenanceStatus.fromJson).toList()
            ..sort(MaintenanceStatus.byUrgency);

      expect([for (final i in items) i.id], [5, 3, 2, 4, 1]);
    });
  });

  group('maintenance texts', () {
    String days(double left) =>
        maintenanceStatusText(pl, _status('days', left: left));

    test('days round to weeks under six months, then to months', () {
      for (final (left, duration) in [
        (1.0, pl.maintenanceDurationDays(1)),
        (6.4, pl.maintenanceDurationDays(6)),
        (7.0, pl.maintenanceDurationWeeks(1)),
        (12.0, pl.maintenanceDurationWeeks(2)),
        (45.0, pl.maintenanceDurationWeeks(6)),
        (179.0, pl.maintenanceDurationWeeks(26)),
        (180.0, pl.maintenanceDurationMonths(6)),
        (200.0, pl.maintenanceDurationMonths(7)),
      ]) {
        expect(days(left), pl.maintenanceTimeLeft(duration), reason: '$left');
      }
    });

    test('under a day is today, or just overdue', () {
      expect(days(0.4), pl.maintenanceDueToday);
      expect(days(0), pl.maintenanceOverdueNow);
      expect(days(-0.9), pl.maintenanceOverdueNow);
      expect(
        days(-14),
        pl.maintenanceOverdueBy(pl.maintenanceDurationWeeks(2)),
      );
    });

    test('hours, prints and grams are written in their own unit', () {
      String text(String unit, double left) =>
          maintenanceStatusText(pl, _status(unit, left: left));

      expect(text('hours', 14.4), pl.maintenanceTimeLeft('14h'));
      expect(text('hours', -30), pl.maintenanceOverdueBy('1.3d'));
      expect(
        text('prints', 12),
        pl.maintenanceTimeLeft(pl.maintenanceDurationPrints(12)),
      );
      expect(
        text('prints', -3),
        pl.maintenanceOverdueBy(pl.maintenanceDurationPrints(3)),
      );
      expect(text('grams', 350), pl.maintenanceTimeLeft('350\u00a0g'));
      expect(text('grams', -1200), pl.maintenanceOverdueBy('1.2\u00a0kg'));
    });

    // `getStatusText`: "due in" only once the server warns.
    test('what is left reads "due in" only once the task is warned of', () {
      for (final (unit, duration) in [
        ('hours', '5.0h'),
        ('days', pl.maintenanceDurationDays(5)),
        ('prints', pl.maintenanceDurationPrints(5)),
        ('grams', '5\u00a0g'),
      ]) {
        String text({required bool warning}) => maintenanceStatusText(
          pl,
          MaintenanceStatus.fromJson(_task(1, unit, left: 5, warning: warning)),
        );

        expect(text(warning: false), pl.maintenanceTimeLeft(duration));
        expect(text(warning: true), pl.maintenanceDueIn(duration));
      }
    });

    test('a muted task says only that it is off, in every unit and state', () {
      for (final unit in ['hours', 'days', 'prints', 'grams']) {
        for (final left in [5.0, -5.0]) {
          final item = MaintenanceStatus.fromJson({
            ..._task(1, unit, left: left, warning: left > 0),
            'enabled': false,
          });
          expect(
            maintenanceStatusText(pl, item),
            pl.maintenanceDisabled,
            reason: '$unit $left',
          );
        }
      }
    });

    // `formatDuration`'s branch for print hours, at each edge.
    test('print hours turn into minutes, days, weeks and months', () {
      for (final (hours, text) in [
        (0.0, '0m'),
        (0.5, '30m'),
        (0.99, '59m'),
        (1.0, '1.0h'),
        (9.94, '9.9h'),
        (10.0, '10h'),
        (23.4, '23h'),
        (24.0, '1.0d'),
        (47.0, '2.0d'),
        (48.0, '2d'),
        (167.0, '7d'),
        (168.0, '1.0w'),
        (336.0, '2w'),
        (2015.0, '12w'),
        (2016.0, '3mo'),
        (8760.0, '13mo'),
      ]) {
        expect(formatPrintHours(hours), text, reason: '$hours');
      }
    });

    test('grams turn into kilograms from 1000, whole from 10 kg', () {
      expect(
        [0.0, 999.4, 1000.0, 9949.0, 12400.0].map(formatMaintenanceGrams),
        ['0\u00a0g', '999\u00a0g', '1.0\u00a0kg', '9.9\u00a0kg', '12\u00a0kg'],
      );
    });

    test('how often a task comes round, in each unit', () {
      String every(MaintenanceInterval unit, double n) =>
          maintenanceEveryText(pl, unit, n);

      expect(
        every(MaintenanceInterval.hours, 250),
        pl.maintenanceEveryHours(250),
      );
      expect(every(MaintenanceInterval.days, 90), pl.maintenanceEveryDays(90));
      expect(
        every(MaintenanceInterval.prints, 50),
        pl.maintenanceEveryPrints(50),
      );
      expect(
        every(MaintenanceInterval.grams, 1000),
        pl.maintenanceEveryWeight('1.0\u00a0kg'),
      );
    });
  });

  /// A server with one printer whose overview holds [tasks]. [counted] is
  /// whether its payload names the count fields.
  Future<({RequestLog log, MaintenanceRepository repo})> open(
    WidgetTester tester,
    Widget screen, {
    required List<Map<String, Object?>> tasks,
    bool counted = true,
    List<Map<String, Object?>> types = const [],
    double scale = 1,
  }) async {
    useLogicalWindow(tester, const Size(360, 2000));
    SharedPreferences.setMockInitialValues({});
    final dio = testDio();
    final rows = [
      for (final task in tasks)
        counted
            ? task
            : ({...task}
                ..remove('count_since_maintenance')
                ..remove('count_until_due')),
    ];
    mockServer(dio)
      ..onGet(
        '/api/v1/maintenance/overview',
        (s) => s.reply(200, [
          {'printer_id': 1, 'printer_name': 'X1C', 'maintenance_items': rows},
        ]),
      )
      ..onGet('/api/v1/maintenance/types', (s) => s.reply(200, types))
      ..onPost(
        '/api/v1/maintenance/types',
        (s) => s.reply(200, {'id': 9, 'name': 'Purge chute'}),
        data: Matchers.any,
      )
      ..onPost(
        '/api/v1/maintenance/printers/1/assign/9',
        (s) => s.reply(200, {}),
      )
      ..onPatch(
        '/api/v1/maintenance/types/5',
        (s) => s.reply(200, {'id': 5, 'name': 'Clean carbon rods'}),
        data: Matchers.any,
      )
      ..onPatch(
        '/api/v1/maintenance/items/1',
        (s) => s.reply(200, {}),
        data: Matchers.any,
      );
    final log = captureRequests(dio);
    final repo = MaintenanceRepository(dio);
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          maintenanceRepositoryProvider.overrideWithValue(repo),
          sharedPreferencesProvider.overrideWithValue(
            await SharedPreferences.getInstance(),
          ),
          fakeServerProfileOverride(),
          currentUserOverride(null),
        ],
        child: plApp(screen, builder: textScaled(scale)),
      ),
    );
    await tester.pumpAndSettle();
    return (log: log, repo: repo);
  }

  final fourUnits = [
    _task(1, 'grams', left: -1200, every: 1000, type: 5),
    _task(2, 'hours', left: 14, every: 250, type: 1, warning: true),
    _task(3, 'prints', left: 12, every: 50, type: 6),
    _task(4, 'days', left: 45, every: 90, type: 7),
  ];

  for (final scale in testTextScales) {
    testWidgets('each task says what is left in its unit, behind its glyph, at '
        'text scale $scale', (tester) async {
      await open(
        tester,
        const MaintenanceScreen(),
        tasks: fourUnits,
        scale: scale,
      );

      for (final item in fourUnits.map(MaintenanceStatus.fromJson)) {
        final text = find.text(maintenanceStatusText(pl, item));
        expect(text, findsOneWidget, reason: item.intervalType);
        final glyph = find.byIcon(maintenanceIntervalIcon(item.interval));
        expect(glyph, findsOneWidget, reason: item.intervalType);
        expect(
          tester.getRect(glyph).right,
          lessThanOrEqualTo(tester.getRect(text).left),
        );
        // The glyph grows with the line it opens.
        expect(tester.getSize(glyph).height, 12 * scale);
      }
    });
  }

  testWidgets('a muted overdue task is grey, not in the urgent orange', (
    tester,
  ) async {
    await open(
      tester,
      const MaintenanceScreen(),
      tasks: [
        {..._task(1, 'prints', left: -3, every: 50), 'enabled': false},
      ],
    );

    final text = find.text(pl.maintenanceDisabled);
    final t = DashTokens.of(tester.element(text));
    expect(tester.widget<Text>(text).style?.color, t.textTertiary);
    expect(
      tester
          .widget<Icon>(
            find.byIcon(maintenanceIntervalIcon(MaintenanceInterval.prints)),
          )
          .color,
      t.textTertiary,
    );
    expect(
      tester.widget<DashProgressBar>(find.byType(DashProgressBar)).color,
      t.textTertiary,
    );
    expect(
      tester.widget<DashIconTile>(find.byType(DashIconTile)).ink,
      t.textSecondary,
    );
  });

  // The web's Reset button is `disabled={!item.enabled}`.
  for (final enabled in [true, false]) {
    testWidgets('a task with enabled=$enabled can be marked done: $enabled', (
      tester,
    ) async {
      final server = await open(
        tester,
        const MaintenanceScreen(),
        tasks: [
          {..._task(1, 'hours', left: -3), 'enabled': enabled},
        ],
      );
      await tester.tap(byLogId('maintenance.perform'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(
        find.text(pl.maintenancePerformConfirm),
        enabled ? findsOneWidget : findsNothing,
      );
      expect(writesOf(server.log.requests), isEmpty);
      // Nor does a tap on the switched-off button fall through to the row,
      // which would open the task's history.
      expect(
        server.log.requests.where((r) => r.path.endsWith('/history')),
        isEmpty,
      );
    });
  }

  Future<void> openTypeFormMenu(WidgetTester tester) async {
    await tester.tap(byLogId('maintenance_settings.add_type'));
    await tester.pumpAndSettle();
    await tester.tap(byLogId('maintenance_type_form.interval_type'));
    await tester.pumpAndSettle();
  }

  Finder option(String unit) =>
      byLogId('maintenance_type_form.interval_type.$unit');

  testWidgets('a server that names no counts is offered hours and days only', (
    tester,
  ) async {
    await open(
      tester,
      const MaintenanceSettingsScreen(),
      tasks: [_task(1, 'hours', left: 5)],
      counted: false,
    );
    await openTypeFormMenu(tester);

    expect(option('days'), findsWidgets);
    expect(option('prints'), findsNothing);
    expect(option('grams'), findsNothing);
  });

  for (final scale in testTextScales) {
    testWidgets('a new counted type starts from its unit\'s number, at text '
        'scale $scale', (tester) async {
      await open(
        tester,
        const MaintenanceSettingsScreen(),
        tasks: [_task(1, 'hours', left: 5)],
        scale: scale,
      );
      await openTypeFormMenu(tester);
      await tester.ensureVisible(option('grams').last);
      await tester.tap(option('grams').last);
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextFormField, '1000'), findsOneWidget);
    });
  }

  testWidgets('a type counted in prints is sent as the server takes it', (
    tester,
  ) async {
    final server = await open(
      tester,
      const MaintenanceSettingsScreen(),
      tasks: [_task(1, 'hours', left: 5)],
    );
    await openTypeFormMenu(tester);
    await tester.ensureVisible(option('prints').last);
    await tester.tap(option('prints').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      byLogId('maintenance_type_form.name'),
      'Purge chute',
    );
    final printer = byLogId('maintenance_type_form.printer');
    await tester.scrollUntilVisible(
      printer,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(printer);
    final save = byLogId('maintenance_type_form.save');
    await tester.scrollUntilVisible(
      save,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(save);
    await tester.pumpAndSettle();

    // Replayed on the docker server by
    // `maintenance_counted_contract_test.dart`.
    expectSentAsRecorded(
      'maintenance_type_prints',
      writesOf(server.log.requests),
    );
  });

  testWidgets('an existing counted type keeps its unit listed on a server that '
      'names no counts', (tester) async {
    await open(
      tester,
      const MaintenanceSettingsScreen(),
      tasks: const [],
      counted: false,
      types: [
        {
          'id': 5,
          'name': 'Purge',
          'default_interval_hours': 1000,
          'interval_type': 'grams',
        },
      ],
    );
    expect(find.text(pl.maintenanceEveryWeight('1.0\u00a0kg')), findsOneWidget);
    await tester.tap(byLogId('maintenance_settings.type'));
    await tester.pumpAndSettle();
    await tester.tap(byLogId('maintenance_type_form.interval_type'));
    await tester.pumpAndSettle();

    expect(option('grams'), findsWidgets);
    expect(option('prints'), findsNothing);
  });

  testWidgets('a default type is edited without its name, which is locked', (
    tester,
  ) async {
    final server = await open(
      tester,
      const MaintenanceSettingsScreen(),
      tasks: const [],
      types: [
        {
          'id': 5,
          'name': 'Clean carbon rods',
          'default_interval_hours': 100,
          'interval_type': 'hours',
          'is_system': true,
        },
      ],
    );
    await tester.tap(byLogId('maintenance_settings.type'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(
            find.ancestor(
              of: find.text('Clean carbon rods'),
              matching: find.byType(TextFormField),
            ),
          )
          .enabled,
      isFalse,
    );
    await tester.enterText(byLogId('maintenance_type_form.interval'), '250');
    await tester.tap(byLogId('maintenance_type_form.save'));
    await tester.pumpAndSettle();

    // The server answers 400 to a name it did not hold (#4052); replayed on
    // the docker server by `maintenance_counted_contract_test.dart`.
    expectSentAsRecorded(
      'maintenance_system_type_edit',
      writesOf(server.log.requests),
    );
  });

  testWidgets('a custom type is still sent with its name when edited', (
    tester,
  ) async {
    final server = await open(
      tester,
      const MaintenanceSettingsScreen(),
      tasks: const [],
      types: [
        {
          'id': 5,
          'name': 'Lube rods',
          'default_interval_hours': 100,
          'interval_type': 'hours',
        },
      ],
    );
    await tester.tap(byLogId('maintenance_settings.type'));
    await tester.pumpAndSettle();
    await tester.enterText(byLogId('maintenance_type_form.name'), 'Lube');
    await tester.tap(byLogId('maintenance_type_form.save'));
    await tester.pumpAndSettle();

    expect(
      writesOf(server.log.requests).single.body,
      containsPair('name', 'Lube'),
    );
  });

  testWidgets('resetting a task\'s interval drops its unit override too', (
    tester,
  ) async {
    final server = await open(
      tester,
      const MaintenanceSettingsScreen(),
      tasks: [_task(1, 'prints', left: 5, every: 50)],
    );
    await tester.tap(byLogId('maintenance_settings.interval'));
    await tester.pumpAndSettle();
    expect(find.text(pl.maintenanceIntervalPrints), findsOneWidget);
    await tester.tap(byLogId('interval_edit.reset'));
    await tester.pumpAndSettle();

    final writes = writesOf(server.log.requests);
    expect(writes.single.body, {
      'custom_interval_hours': null,
      'custom_interval_type': null,
    });
    expectSentAsRecorded('maintenance_interval_reset', writes);
  });

  group('the counted gate', () {
    Future<bool> supportedAfter(List<Map<String, Object?>> items) async {
      final dio = testDio();
      mockServer(dio).onGet(
        '/api/v1/maintenance/overview',
        (s) => s.reply(200, [
          {'printer_id': 1, 'printer_name': 'X', 'maintenance_items': items},
        ]),
      );
      final repo = MaintenanceRepository(dio);
      await repo.fetchOverview();
      return repo.countedCapability.supported;
    }

    test('is settled by the count fields of the overview', () async {
      // Null on a clock task, but named.
      expect(await supportedAfter([_task(1, 'hours', left: 5)]), isTrue);
      expect(
        await supportedAfter([
          _task(1, 'hours', left: 5)
            ..remove('count_since_maintenance')
            ..remove('count_until_due'),
        ]),
        isFalse,
      );
    });

    test('is settled by one printer\'s list as well', () async {
      final dio = testDio();
      mockServer(dio).onGet(
        '/api/v1/maintenance/printers/1',
        (s) => s.reply(200, {
          'printer_id': 1,
          'printer_name': 'X',
          'maintenance_items': [_task(1, 'hours', left: 5)],
        }),
      );
      final repo = MaintenanceRepository(dio);
      await repo.fetchPrinter(1);

      expect(await repo.countedCapability.supported, isTrue);
    });

    test('says no while no task and no version have spoken', () async {
      expect(await supportedAfter(const []), isFalse);
    });
  });
}
