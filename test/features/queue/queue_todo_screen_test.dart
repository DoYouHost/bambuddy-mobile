import 'dart:async';

import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/core/models/queue_todo.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/features/queue/queue_history.dart';
import 'package:bambuddy_mobile/features/queue/queue_providers.dart';
import 'package:bambuddy_mobile/features/queue/queue_screen.dart';
import 'package:bambuddy_mobile/features/queue/queue_todo_view.dart';
import 'package:bambuddy_mobile/l10n/app_localizations.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';
import 'queue_fakes.dart';

/// The queue's To do tab (server #3615): what each waiting job needs a person for.
class _FixedTodo extends QueueTodoNotifier {
  _FixedTodo(this._todo);

  QueueTodo _todo;
  int refreshes = 0;

  /// When set, a refresh waits here for the test.
  Completer<void>? hold;

  @override
  Future<QueueTodo> build() async => _todo;

  @override
  Future<void> refresh() async {
    refreshes++;
    await hold?.future;
  }

  void put(QueueTodo todo) {
    _todo = todo;
    state = AsyncData(todo);
  }
}

/// The history, empty: the Queue screen builds it when its tab is opened.
class _EmptyHistory extends QueueHistoryNotifier {
  static int refreshes = 0;

  @override
  Future<void> refresh() async => refreshes++;

  @override
  Future<QueueHistoryState> build() async => (
    items: const <QueueItem>[],
    total: 0,
    serverOrdered: true,
    limit: 50,
    label: '',
  );
}

/// What the server's answer about the route is, for a test that changes it.
final _served = StateProvider<AsyncValue<bool>>((ref) => const AsyncData(true));

Map<String, dynamic> _job(int id, String name, {bool canStart = false}) => {
  'id': id,
  'name': name,
  'can_start': canStart,
};

QueueTodo _todo(List<Map<String, dynamic>> groups) => QueueTodo.fromJson({
  'count': groups.fold<int>(0, (n, g) => n + (g['entries'] as List).length),
  'groups': groups,
});

Map<String, dynamic> _printer(
  String name,
  List<Map<String, dynamic>> entries, {
  int id = 3,
}) => {
  'printer_id': id,
  'printer_name': name,
  'printer_model': 'A1',
  'entries': entries,
};

final _demo = _todo([
  _printer('A1 mini', [
    {
      'kind': 'plate_clear',
      'jobs': [_job(1, 'Plate swap job')],
    },
    {
      'kind': 'plate_changer_empty',
      'plate_capacity': 10,
      'jobs': [_job(1, 'Plate swap job')],
    },
  ]),
  _printer('X1 Carbon', id: 1, [
    {
      'kind': 'sensor_interlock',
      'detail': 'Enclosure door is open',
      'jobs': [_job(2, 'Bin')],
    },
    {
      'kind': 'load_filament',
      'jobs': [_job(2, 'Bin')],
      'filaments': [
        {'type': 'PETG', 'color': '#FFFFFF', 'color_name': 'White'},
      ],
    },
  ]),
  {
    'printer_id': null,
    'printer_name': 'X1C',
    'target_model': 'X1C',
    'printer_model': 'X1C',
    'entries': [
      {
        'kind': 'load_filament',
        'jobs': [_job(3, 'Links')],
        'printers': [
          {'id': 5, 'name': 'X1 Carbon #2'},
        ],
        'filaments': [
          {
            'type': 'PLA',
            'color': '#FF6A13',
            'color_name': 'Orange',
            'short': true,
            'required_grams': 30,
            'short_trays': [
              {'ams_id': 0, 'tray_id': 1, 'remaining_grams': 12},
            ],
          },
          {
            'type': 'PETG',
            'color': '#1E88E5',
            'color_name': 'Blue',
            'no_stock': true,
          },
        ],
      },
    ],
  },
  {
    'printer_id': null,
    'printer_name': '',
    'entries': [
      {
        'kind': 'start_staged',
        'jobs': [_job(4, 'Staged', canStart: true)],
      },
    ],
  },
]);

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Widget screen({
    QueueTodo? todo,
    bool served = true,
    List<QueueItem> queue = const [],
    List<Override> extra = const [],
    Widget Function(Widget)? app,
  }) => ProviderScope(
    retry: neverRetry,
    overrides: layerOverrides([
      queueProvider.overrideWith(() => FakeQueue(queue)),
      noServerProfileOverride,
      inertStatusesOverride,
      queueHistoryProvider.overrideWith(_EmptyHistory.new),
      sharedPreferencesProvider.overrideWithValue(prefs),
      queueTodoSupportedProvider.overrideWith((ref) {
        final live = ref.watch(_served);
        return served ? live : const AsyncData(false);
      }),
      queueTodoProvider.overrideWith(() => _FixedTodo(todo ?? _demo)),
    ], extra),
    child: (app ?? plApp)(const QueueScreen()),
  );

  Future<void> open(WidgetTester tester, Widget w) async {
    usePhoneWindow(tester, dp: 2400);
    await tester.pumpWidget(w);
    await tester.pumpAndSettle();
  }

  Future<void> openTab(WidgetTester tester) async {
    await tester.tap(byLogId('queue.tab_todo'));
    await tester.pumpAndSettle();
  }

  group('the tab', () {
    testWidgets('is there only where the server has the route', (tester) async {
      await open(tester, screen(served: false));

      expect(byLogId('queue.tab_todo'), findsNothing);
      expect(byLogId('queue.tab_history'), findsOneWidget);
    });

    testWidgets('carries the count beside its label, on one line', (
      tester,
    ) async {
      await open(tester, screen());

      final label = tester.getCenter(find.text(pl.queueTodoTab));
      final count = tester.getCenter(
        find.descendant(
          of: byLogId('queue.tab_todo'),
          matching: find.text('6'),
        ),
      );
      expect((label.dy - count.dy).abs(), lessThan(2));
      expect(count.dx, greaterThan(label.dx));
    });

    testWidgets('rolls the digit of its count when the count changes', (
      tester,
    ) async {
      await open(tester, screen());
      final notifier =
          ProviderScope.containerOf(
                tester.element(find.byType(QueueScreen)),
              ).read(queueTodoProvider.notifier)
              as _FixedTodo;
      Text count(String digit) => tester
          .widgetList<Text>(
            find.descendant(
              of: byLogId('queue.tab_todo'),
              matching: find.byType(Text),
            ),
          )
          .singleWhere(
            (t) => (t.textSpan?.toPlainText() ?? t.data ?? '') == digit,
          );
      expect(count('6').textSpan, isNull);

      notifier.put(
        _todo([
          _printer('A1 mini', [
            for (var i = 0; i < 7; i++)
              {
                'kind': 'plate_clear',
                'jobs': [_job(i, 'Job $i')],
              },
          ]),
        ]),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(count('7').textSpan, isA<TextSpan>());
      await tester.pumpAndSettle();
      expect(count('7').data, '7');
    });

    testWidgets('no count when there is nothing to do', (tester) async {
      await open(tester, screen(todo: QueueTodo.empty));

      expect(
        find.descendant(
          of: byLogId('queue.tab_todo'),
          matching: find.text('0'),
        ),
        findsNothing,
      );
      await openTab(tester);
      expect(find.text(pl.queueTodoEmpty), findsOneWidget);
    });

    testWidgets('leaves the Start next button and the pill to the queue tab', (
      tester,
    ) async {
      await open(
        tester,
        screen(
          queue: [
            QueueItem.fromJson({
              'id': 1,
              'position': 1,
              'status': 'pending',
              'archive_id': 7,
            }),
          ],
        ),
      );
      expect(byLogId('queue.start_next'), findsOneWidget);

      await openTab(tester);

      expect(byLogId('queue.start_next'), findsNothing);
    });

    testWidgets('appearing keeps the tab the user is on', (tester) async {
      await open(tester, screen());
      final container = ProviderScope.containerOf(
        tester.element(find.byType(QueueScreen)),
      );
      container.read(_served.notifier).state = const AsyncData(false);
      await tester.pumpAndSettle();
      expect(byLogId('queue.tab_todo'), findsNothing);
      await tester.tap(byLogId('queue.tab_history'));
      await tester.pumpAndSettle();

      container.read(_served.notifier).state = const AsyncData(true);
      await tester.pumpAndSettle();

      expect(byLogId('queue.tab_todo'), findsOneWidget);
      expect(tester.widget<TabBar>(find.byType(TabBar)).controller!.index, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('going away while it is shown falls back to the last tab '
        'there is, and reads it afresh', (tester) async {
      await open(tester, screen());
      await openTab(tester);
      _EmptyHistory.refreshes = 0;
      final container = ProviderScope.containerOf(
        tester.element(find.byType(QueueScreen)),
      );

      container.read(_served.notifier).state = const AsyncData(false);
      await tester.pumpAndSettle();

      expect(byLogId('queue.tab_todo'), findsNothing);
      expect(tester.widget<TabBar>(find.byType(TabBar)).controller!.index, 1);
      expect(_EmptyHistory.refreshes, 1, reason: 'the history is news now');
      expect(tester.takeException(), isNull);
    });

    testWidgets('going away while another tab of the app is shown reads '
        'nothing', (tester) async {
      // The shell keeps this screen mounted under the other tabs, so a tab the
      // route falls back to is no news to anyone.
      final shown = ValueNotifier(true);
      addTearDown(shown.dispose);
      await open(
        tester,
        screen(
          app: (child) => ValueListenableBuilder<bool>(
            valueListenable: shown,
            builder: (_, on, _) => plApp(TickerMode(enabled: on, child: child)),
          ),
        ),
      );
      await openTab(tester);
      shown.value = false;
      await tester.pump();
      _EmptyHistory.refreshes = 0;

      ProviderScope.containerOf(
        tester.element(find.byType(QueueScreen, skipOffstage: false)),
      ).read(_served.notifier).state = const AsyncData(
        false,
      );
      await tester.pumpAndSettle();

      expect(_EmptyHistory.refreshes, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('leaving the screen right after the tabs changed disposes '
        'every controller', (tester) async {
      await open(tester, screen());
      final container = ProviderScope.containerOf(
        tester.element(find.byType(QueueScreen)),
      );

      container.read(_served.notifier).state = const AsyncData(false);
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });

  group('the bar scrolls only when the labels need it', () {
    Widget enApp(Widget child) => MaterialApp(
      theme: buildDashThemeData(Brightness.light, brand: bambuddyBrand),
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    );

    bool scrolls(WidgetTester tester) =>
        tester.widget<TabBar>(find.byType(TabBar)).isScrollable;

    testWidgets('three short labels in a narrow bar stay evenly spread', (
      tester,
    ) async {
      await open(tester, screen(app: enApp));

      expect(scrolls(tester), isFalse);
    });

    testWidgets('and two tabs never scroll, whatever the size', (tester) async {
      usePhoneWindow(tester, dp: 2400);
      await tester.pumpWidget(
        screen(served: false, app: (c) => enApp(textScaledHome(c, 2))),
      );
      await tester.pumpAndSettle();

      expect(scrolls(tester), isFalse);
    });

    for (final scale in testTextScales) {
      testWidgets('no label is cut off at text $scale', (tester) async {
        usePhoneWindow(tester, dp: 2400);
        await tester.pumpWidget(
          screen(app: (c) => plApp(c, builder: textScaled(scale))),
        );
        await tester.pumpAndSettle();

        for (final id in [
          'queue.tab_queue',
          'queue.tab_history',
          'queue.tab_todo',
        ]) {
          final tab = tester.getRect(byLogId(id));
          final text = tester.getRect(
            find.descendant(of: byLogId(id), matching: find.byType(Text)).first,
          );
          expect(text.left, greaterThanOrEqualTo(tab.left), reason: id);
          expect(text.right, lessThanOrEqualTo(tab.right), reason: id);
        }
        // The count, too: it is the widest thing on the bar.
        final tab = tester.getRect(byLogId('queue.tab_todo'));
        final count = tester.getRect(
          find.descendant(
            of: byLogId('queue.tab_todo'),
            matching: find.text('6'),
          ),
        );
        expect(count.right, lessThanOrEqualTo(tab.right));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('at 200% the bar scrolls, and the tab can still be reached', (
      tester,
    ) async {
      usePhoneWindow(tester, dp: 2400);
      await tester.pumpWidget(
        screen(app: (c) => plApp(c, builder: textScaled(testTextScales.last))),
      );
      await tester.pumpAndSettle();

      expect(scrolls(tester), isTrue);
      await tester.ensureVisible(byLogId('queue.tab_todo'));
      await tester.tap(byLogId('queue.tab_todo'));
      await tester.pumpAndSettle();
      expect(find.text(pl.queueTodoPlateClear), findsOneWidget);
    });
  });

  group('the list', () {
    testWidgets('names the groups the way the web does', (tester) async {
      await open(tester, screen());
      await openTab(tester);

      expect(find.text('A1 mini'), findsOneWidget);
      expect(find.text('X1 Carbon'), findsOneWidget);
      expect(find.text(pl.queueEditAnyModel('X1C')), findsOneWidget);
      expect(
        find.text(pl.printLogAnyPrinter),
        findsOneWidget,
        reason: 'a group the server named nothing for',
      );
    });

    testWidgets('says what each entry waits for', (tester) async {
      await open(tester, screen());
      await openTab(tester);

      for (final text in [
        pl.queueTodoPlateClear,
        pl.queueTodoPlateChangerEmpty,
        pl.queueTodoSensor,
        pl.queueTodoLoadFilament,
        pl.queueTodoStartStaged,
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.text('Enclosure door is open'), findsOneWidget);
    });

    testWidgets('a model group names the printers where loading lets it '
        'start', (tester) async {
      await open(tester, screen());
      await openTab(tester);

      expect(
        find.text(pl.queueTodoLoadFilamentOn('X1 Carbon #2')),
        findsOneWidget,
      );
    });

    testWidgets('a short spool says how short, and a missing one says it is '
        'out of stock', (tester) async {
      await open(tester, screen());
      await openTab(tester);
      await tester.scrollUntilVisible(
        find.textContaining('PETG Blue', findRichText: true),
        200,
        scrollable: find
            .descendant(
              of: find.byType(QueueTodoView),
              matching: find.byType(Scrollable),
            )
            .first,
      );

      expect(
        find.textContaining('PLA Orange', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining(pl.queueTodoNoStock, findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('an unknown kind is listed with the server\'s own words', (
      tester,
    ) async {
      await open(
        tester,
        screen(
          todo: _todo([
            _printer('X1', [
              {
                'kind': 'filament_dry',
                'detail': 'Dry the spool first',
                'jobs': [_job(1, 'A')],
              },
            ]),
          ]),
        ),
      );
      await openTab(tester);

      expect(find.text('Dry the spool first'), findsOneWidget);
    });

    testWidgets('three jobs are a count, not a line of names', (tester) async {
      await open(
        tester,
        screen(
          todo: _todo([
            _printer('X1', [
              {
                'kind': 'plate_clear',
                'jobs': [_job(1, 'A'), _job(2, 'B'), _job(3, 'C')],
              },
            ]),
          ]),
        ),
      );
      await openTab(tester);

      expect(find.text(pl.queueTodoJobs(3)), findsOneWidget);
      expect(find.text('A, B, C'), findsNothing);
    });
  });

  group('the rack hotend of a filament', () {
    QueueTodo sliced(
      String flow, {
      String diameter = '0.6',
      bool noStock = false,
      int? nozzle,
    }) => _todo([
      _printer('H3C', [
        {
          'kind': 'load_filament',
          'jobs': [_job(1, 'A')],
          'filaments': [
            {
              'type': 'PETG',
              'color': '#000000',
              'color_name': 'Black',
              'nozzle': nozzle,
              'hotend_diameter': diameter,
              'hotend_volume_type': flow,
              'no_stock': noStock,
            },
          ],
        },
      ]),
    ]);

    Future<void> show(
      WidgetTester tester,
      QueueTodo todo, {
      Widget Function(Widget)? app,
    }) async {
      await open(tester, screen(todo: todo, app: app));
      await openTab(tester);
    }

    testWidgets('follows the nozzle side and precedes the stock note', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await show(tester, sliced('High Flow', nozzle: 1, noStock: true));

      final line =
          'PETG Black (${pl.extruderLeft}) '
          '(0.6 ${pl.nozzleFlowHigh}) (${pl.queueTodoNoStock})';
      expect(find.text(line, findRichText: true), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(RegExp.escape(line))),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('is left out where the file names none', (tester) async {
      await show(tester, sliced('High Flow', diameter: ''));

      expect(find.text('PETG Black', findRichText: true), findsOneWidget);
    });

    testWidgets('reads each flow as the web does', (tester) async {
      for (final (wire, shown) in [
        ('Standard', pl.nozzleFlowStandard),
        ('TPU High Flow', pl.nozzleFlowTpuHigh),
        ('TPU285', pl.nozzleFlowTpu285),
        ('E3D High Flow', pl.nozzleFlowE3dHigh),
        ('Ultra Flow', 'Ultra Flow'),
        ('', ''),
      ]) {
        await tester.pumpWidget(const SizedBox.shrink());
        await show(tester, sliced(wire));

        final label = ['0.6', shown].where((s) => s.isNotEmpty).join(' ');
        expect(
          find.text('PETG Black ($label)', findRichText: true),
          findsOneWidget,
          reason: wire,
        );
      }
    });

    for (final scale in testTextScales) {
      testWidgets('wraps without overflow in German at text $scale', (
        tester,
      ) async {
        final de = lookupAppLocalizations(const Locale('de'));
        await open(
          tester,
          screen(
            todo: sliced('TPU High Flow', nozzle: 0, noStock: true),
            // The delegates of `plApp`, which carry every locale's Material
            // strings; only the language differs.
            app: (child) {
              final base = plApp(child) as MaterialApp;
              return MaterialApp(
                theme: base.theme,
                locale: const Locale('de'),
                localizationsDelegates: base.localizationsDelegates,
                supportedLocales: base.supportedLocales,
                builder: textScaled(scale),
                home: child,
              );
            },
          ),
        );
        // At 200% the tab bar scrolls and this tab starts off screen.
        await tester.ensureVisible(byLogId('queue.tab_todo'));
        await tester.pumpAndSettle();
        await openTab(tester);

        expect(
          find.textContaining(de.nozzleFlowTpuHigh, findRichText: true),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('the buttons', () {
    FilledButton button(WidgetTester tester, String id) => tester.widget(
      find.descendant(of: byLogId(id), matching: find.byType(FilledButton)),
    );

    Finder listScroll() => find
        .descendant(
          of: find.byType(QueueTodoView),
          matching: find.byType(Scrollable),
        )
        .first;

    Future<RecordingCommands> openWith(
      WidgetTester tester, {
      List<Override> extra = const [],
      List<QueueItem> queue = const [],
    }) async {
      final commands = RecordingCommands();
      await open(
        tester,
        screen(
          queue: queue,
          extra: [
            printerCommandsRepositoryProvider.overrideWithValue(commands),
            ...extra,
          ],
        ),
      );
      await openTab(tester);
      return commands;
    }

    testWidgets('confirm the plate of that printer', (tester) async {
      final commands = await openWith(tester);

      await tester.tap(byLogId('queue.todo.plate_clear'));
      await tester.pumpAndSettle();

      expect(commands.calls, ['clearPlate:3']);
      expect(find.text(pl.plateClearedSnack), findsOneWidget);
    });

    testWidgets('refill asks first, then resets that printer', (tester) async {
      final commands = await openWith(tester);

      await tester.tap(byLogId('queue.todo.refill'));
      await tester.pumpAndSettle();
      expect(commands.calls, isEmpty);
      await tester.tap(find.text(pl.plateRefillAction).last);
      await tester.pumpAndSettle();

      expect(commands.calls, ['refillPlates:3']);
    });

    testWidgets('both are shut without printers:clear_plate', (tester) async {
      await openWith(
        tester,
        extra: [
          currentUserOverride(
            const CurrentUser(id: 7, username: 'op', isAdmin: false),
          ),
        ],
      );

      for (final id in ['queue.todo.plate_clear', 'queue.todo.refill']) {
        expect(button(tester, id).onPressed, isNull, reason: id);
      }
    });

    testWidgets('a staged job starts only where the server says the caller '
        'may, and the app has the job', (tester) async {
      await openWith(tester);
      await tester.scrollUntilVisible(
        byLogId('queue.todo.start'),
        200,
        scrollable: listScroll(),
      );
      expect(
        button(tester, 'queue.todo.start').onPressed,
        isNull,
        reason: 'the queue the app holds does not list job 4 yet',
      );

      await tester.pumpWidget(const SizedBox());
      await openWith(
        tester,
        queue: [
          QueueItem.fromJson({
            'id': 4,
            'position': 1,
            'status': 'pending',
            'manual_start': true,
            'archive_id': 7,
          }),
        ],
      );
      await tester.scrollUntilVisible(
        byLogId('queue.todo.start'),
        200,
        scrollable: listScroll(),
      );
      expect(button(tester, 'queue.todo.start').onPressed, isNotNull);
    });
  });

  // A primary `ListView` takes the pull whatever its length, so the view sets no
  // physics of its own: the test is what says so (a review claimed otherwise).
  testWidgets('a short list still takes the pull that reloads it', (
    tester,
  ) async {
    final todo = _FixedTodo(
      _todo([
        _printer('A1 mini', [
          {
            'kind': 'plate_clear',
            'jobs': [_job(1, 'A')],
          },
        ]),
      ]),
    );
    await open(
      tester,
      screen(extra: [queueTodoProvider.overrideWith(() => todo)]),
    );
    await openTab(tester);

    // Far enough for the indicator: it arms at a quarter of the viewport, and the
    // test window is a tall one.
    await tester.drag(
      find.descendant(
        of: find.byType(QueueTodoView),
        matching: find.byType(ListView),
      ),
      const Offset(0, 1400),
    );
    await tester.pumpAndSettle();

    expect(todo.refreshes, greaterThan(0));
  });

  testWidgets('the plate button waits for its answer, then reloads the list', (
    tester,
  ) async {
    final todo = _FixedTodo(_demo);
    final commands = RecordingCommands()..gate = Completer<void>();
    await open(
      tester,
      screen(
        extra: [
          queueTodoProvider.overrideWith(() => todo),
          printerCommandsRepositoryProvider.overrideWithValue(commands),
        ],
      ),
    );
    await openTab(tester);

    await tester.tap(byLogId('queue.todo.plate_clear'));
    await tester.pump();
    final button = tester.widget<FilledButton>(
      find.descendant(
        of: byLogId('queue.todo.plate_clear'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(button.onPressed, isNull, reason: 'a second tap waits');
    expect(todo.refreshes, 0);

    todo.hold = Completer<void>();
    commands.gate!.complete();
    await tester.pump();
    await tester.pump();

    expect(commands.calls, ['clearPlate:3']);
    expect(todo.refreshes, 1, reason: 'the entry goes when the list says so');
    expect(
      tester
          .widget<FilledButton>(
            find.descendant(
              of: byLogId('queue.todo.plate_clear'),
              matching: find.byType(FilledButton),
            ),
          )
          .onPressed,
      isNull,
      reason: 'still shut while the list is being asked',
    );

    todo.hold!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('a confirmation in flight stays with its printer when another '
      'group is listed above it', (tester) async {
    final todo = _FixedTodo(_demo);
    final commands = RecordingCommands()..gate = Completer<void>();
    await open(
      tester,
      screen(
        extra: [
          queueTodoProvider.overrideWith(() => todo),
          printerCommandsRepositoryProvider.overrideWithValue(commands),
        ],
      ),
    );
    await openTab(tester);
    await tester.tap(byLogId('queue.todo.plate_clear'));
    await tester.pump();

    todo.put(
      _todo([
        _printer('Newcomer', id: 9, [
          {
            'kind': 'plate_clear',
            'jobs': [_job(8, 'Fresh')],
          },
        ]),
        ..._demo.groups
            .map(
              (g) => _printer(g.printerName, id: g.printerId ?? 0, [
                for (final e in g.entries)
                  if (e.kind == QueueTodoKind.plateClear)
                    {
                      'kind': 'plate_clear',
                      'jobs': [_job(1, 'Plate swap job')],
                    },
              ]),
            )
            .take(1),
      ]),
    );
    await tester.pump();

    final buttons = find.descendant(
      of: byLogId('queue.todo.plate_clear'),
      matching: find.byType(FilledButton),
    );
    expect(buttons, findsNWidgets(2));
    expect(
      tester.widget<FilledButton>(buttons.first).onPressed,
      isNotNull,
      reason: 'the newcomer is not the printer that was confirmed',
    );
    expect(
      tester.widget<FilledButton>(buttons.last).onPressed,
      isNull,
      reason: 'the printer that was confirmed is still waiting for its answer',
    );

    commands.gate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('the list follows the queue: a new answer replaces it', (
    tester,
  ) async {
    await open(tester, screen());
    await openTab(tester);
    expect(find.text(pl.queueTodoPlateClear), findsOneWidget);

    ProviderScope.containerOf(tester.element(find.byType(QueueScreen)))
        .read(queueTodoProvider.notifier)
        .let((n) => (n as _FixedTodo).put(QueueTodo.empty));
    await tester.pumpAndSettle();

    expect(find.text(pl.queueTodoPlateClear), findsNothing);
    expect(find.text(pl.queueTodoEmpty), findsOneWidget);
  });
}

extension _Let<T> on T {
  R let<R>(R Function(T) f) => f(this);
}

Widget textScaledHome(Widget child, double scale) => Builder(
  builder: (context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child,
  ),
);
