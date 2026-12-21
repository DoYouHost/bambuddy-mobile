import 'package:clock/clock.dart';
import 'package:bambuddy_mobile/core/models/maintenance.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/features/maintenance/maintenance_format.dart';
import 'package:bambuddy_mobile/features/maintenance/maintenance_providers.dart';
import 'package:bambuddy_mobile/features/maintenance/maintenance_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

/// What moves on the status screen as hours pass and tasks are done: the status
/// line, the urgency colours, the printer's "N due", and a printer's section
/// opening, closing and arriving.
Map<String, Object?> _task(
  int id, {
  required double left,
  double every = 100,
  bool enabled = true,
}) => {
  'id': id,
  'printer_id': 1,
  'maintenance_type_id': id,
  'maintenance_type_name': 'Task $id',
  'interval_hours': every,
  'interval_type': 'hours',
  'hours_since_maintenance': every - left,
  'hours_until_due': left,
  'is_due': left <= 0,
  'is_warning': false,
  'enabled': enabled,
};

PrinterMaintenanceOverview _printer(
  int id,
  List<Map<String, Object?>> tasks, {
  double hours = 100,
}) => PrinterMaintenanceOverview.fromJson({
  'printer_id': id,
  'printer_name': 'Printer $id',
  'total_print_hours': hours,
  'maintenance_items': tasks,
  'due_count': tasks.where((t) => t['is_due'] == true).length,
});

String _status(Map<String, Object?> task) =>
    maintenanceStatusText(pl, MaintenanceStatus.fromJson(task));

class _Live extends MaintenanceOverviewNotifier {
  static _Live? current;
  static List<PrinterMaintenanceOverview> initial = const [];

  @override
  Future<List<PrinterMaintenanceOverview>> build() async {
    current = this;
    return initial;
  }

  void put(List<PrinterMaintenanceOverview> printers) =>
      state = AsyncData(printers);

  // A tab back after 30 s asks to refresh; the fake has no server to ask.
  @override
  Future<void> refresh() async {}
}

void main() {
  test('a look is compared by value, so a refresh that changes no colour hands '
      'the tween an end it already has', () {
    TaskRowLook look({
      Color bar = const Color(0xFF00FF00),
      Color ink = const Color(0xFF00EE00),
      Color status = const Color(0xFF00DD00),
    }) => TaskRowLook(bar: bar, ink: ink, status: status);
    const grey = Color(0xFF999999);

    expect(look(), look());
    expect(look().hashCode, look().hashCode);
    for (final other in [
      look(bar: grey),
      look(ink: grey),
      look(status: grey),
    ]) {
      expect(look(), isNot(other));
    }
    const black = Color(0xFF000000);
    const white = Color(0xFFFFFFFF);
    final half = TaskRowLook.lerp(
      const TaskRowLook(bar: white, ink: white, status: white),
      const TaskRowLook(bar: black, ink: black, status: black),
      0.5,
    );
    for (final colour in [half.bar, half.ink, half.status]) {
      expect(colour, isNot(white));
      expect(colour, isNot(black));
    }
  });

  Future<void> open(
    WidgetTester tester,
    List<PrinterMaintenanceOverview> printers, {
    bool reduced = false,
    bool settle = true,
    double scale = 1,
    bool? shown,
    bool mounted = true,
  }) async {
    SharedPreferences.setMockInitialValues({});
    _Live.initial = printers;
    useLogicalWindow(tester, const Size(411, 2400));
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          maintenanceOverviewProvider.overrideWith(_Live.new),
          maintenanceLogSupportedProvider.overrideWithValue(
            const AsyncData(false),
          ),
          sharedPreferencesProvider.overrideWithValue(
            await SharedPreferences.getInstance(),
          ),
          noServerProfileOverride,
          currentUserOverride(),
        ],
        child: plApp(
          shown == null
              ? const MaintenanceScreen()
              : Column(
                  children: [
                    // Keeps the overview loaded while the tab is hidden, as
                    // the dashboard does in the shell.
                    Consumer(
                      builder: (_, ref, _) {
                        ref.watch(maintenanceOverviewProvider);
                        return const SizedBox.shrink();
                      },
                    ),
                    if (mounted)
                      Expanded(
                        child: TickerMode(
                          enabled: shown,
                          child: const MaintenanceScreen(),
                        ),
                      ),
                  ],
                ),
          builder: (context, child) => textScaled(scale)(
            context,
            Builder(
              builder: (inner) => MediaQuery(
                data: MediaQuery.of(inner).copyWith(disableAnimations: reduced),
                child: child!,
              ),
            ),
          ),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  Future<void> change(
    WidgetTester tester,
    List<PrinterMaintenanceOverview> printers, [
    Duration after = const Duration(milliseconds: 150),
  ]) async {
    _Live.current!.put(printers);
    await tester.pump();
    await tester.pump(after);
  }

  Color bar(WidgetTester tester) =>
      tester.widget<DashProgressBar>(find.byType(DashProgressBar).first).color!;

  /// The colours of a row that follow its urgency along with the bar: the
  /// check button and the status line's ink (the text's, and its unit glyph's).
  List<Color> inks(WidgetTester tester, String status) => [
    tester
        .widget<IconButton>(
          find.descendant(
            of: byLogId('maintenance.perform').first,
            matching: find.byType(IconButton),
          ),
        )
        .color!,
    // A muted task's button is off: its colour is the other one, and it follows
    // the row's tint too.
    tester
        .widget<IconButton>(
          find.descendant(
            of: byLogId('maintenance.perform').first,
            matching: find.byType(IconButton),
          ),
        )
        .disabledColor!,
    tester.widget<Text>(find.text(status)).style!.color!,
    tester
        .widget<Icon>(
          find.byIcon(maintenanceIntervalIcon(MaintenanceInterval.hours)),
        )
        .color!,
  ];

  /// The places of the characters of the one text at [line] that a roll holds
  /// back to draw moving (the rest are the real text, standing still).
  List<int> held(WidgetTester tester, Finder line) {
    final span = tester.widget<Text>(line).textSpan as TextSpan;
    return [
      for (final (i, c) in span.children!.cast<TextSpan>().indexed)
        if (c.style?.color == const Color(0x00000000)) i,
    ];
  }

  Finder badge() => find.byType(DashPill);

  /// How much room the badge takes: its clip, which grows and shrinks, not the
  /// pill inside it, which is as wide as its text throughout.
  double badgeWidth(WidgetTester tester) => tester
      .getSize(
        find.ancestor(of: badge(), matching: find.byType(ClipRect)).first,
      )
      .width;

  group('a task row', () {
    testWidgets('rolls only the digits of its status line that changed', (
      tester,
    ) async {
      final before = _task(1, left: 34);
      final after = _task(1, left: 24);
      await open(tester, [
        _printer(1, [before]),
      ]);
      expect(tester.widget<Text>(find.text(_status(before))).textSpan, isNull);

      await change(tester, [
        _printer(1, [after]),
      ]);

      // Only the digit that differs is held back, not the whole line.
      final changed = [
        for (final c in rollingDiff(_status(before), _status(after))) c.index,
      ];
      expect(changed, hasLength(1));
      expect(held(tester, find.text(_status(after))), changed);
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.text(_status(after))).data, isNotNull);
    });

    testWidgets('a task that falls due turns from green to orange over a '
        'tint', (tester) async {
      final ok = _task(1, left: 5);
      final due = _task(1, left: -5);
      await open(tester, [
        _printer(1, [ok]),
      ]);
      final barOk = bar(tester);
      final inksOk = inks(tester, _status(ok));

      await change(tester, [
        _printer(1, [due]),
      ]);
      final barBetween = bar(tester);
      final inksBetween = inks(tester, _status(due));
      await tester.pumpAndSettle();
      final barDue = bar(tester);
      final inksDue = inks(tester, _status(due));

      expect(barDue, isNot(barOk));
      expect(barBetween, isNot(barOk));
      expect(barBetween, isNot(barDue));
      for (var i = 0; i < inksOk.length; i++) {
        expect(inksDue[i], isNot(inksOk[i]), reason: 'ink $i ends elsewhere');
        expect(inksBetween[i], isNot(inksOk[i]), reason: 'ink $i has started');
        expect(
          inksBetween[i],
          isNot(inksDue[i]),
          reason: 'ink $i is on its way',
        );
      }
    });

    testWidgets('and a task that is done turns back', (tester) async {
      await open(tester, [
        _printer(1, [_task(1, left: -5)]),
      ]);
      final due = bar(tester);

      await change(tester, [
        _printer(1, [_task(1, left: 100)]),
      ]);
      final between = bar(tester);
      await tester.pumpAndSettle();

      expect(between, isNot(due));
      expect(between, isNot(bar(tester)));
    });

    testWidgets('a refresh half-way through a tint, to the same urgency, does '
        'not start it over', (tester) async {
      await open(tester, [
        _printer(1, [_task(1, left: 5)]),
      ]);

      await change(tester, [
        _printer(1, [_task(1, left: -5)]),
      ]);
      // Another hour has passed: still overdue, nothing for the tint to do.
      await change(tester, [
        _printer(1, [_task(1, left: -6)]),
      ], const Duration(milliseconds: 260));

      // 410 ms after the task fell due: a tint that began again at the refresh
      // would be 260 ms into its own 400.
      final orange = DashTokens.of(
        tester.element(find.byType(DashProgressBar).first),
      ).accentOrange;
      expect(bar(tester), orange);
      await tester.pumpAndSettle();
    });

    testWidgets('is instant where animations are off', (tester) async {
      await open(tester, [
        _printer(1, [_task(1, left: 5)]),
      ], reduced: true);
      final ok = bar(tester);

      await change(tester, [
        _printer(1, [_task(1, left: -5)]),
      ], const Duration(milliseconds: 1));
      final oneFrame = bar(tester);
      await tester.pumpAndSettle();

      expect(oneFrame, isNot(ok));
      expect(oneFrame, bar(tester), reason: 'no step on the way');
      expect(
        tester.widget<Text>(find.text(_status(_task(1, left: -5)))).data,
        isNotNull,
      );
    });
  });

  group('the "N due" badge', () {
    testWidgets('grows in when the first task falls due', (tester) async {
      await open(tester, [
        _printer(1, [_task(1, left: 5)]),
      ]);
      expect(badge(), findsNothing);

      await change(tester, [
        _printer(1, [_task(1, left: -5)]),
      ]);
      final between = badgeWidth(tester);
      await tester.pumpAndSettle();

      expect(badge(), findsOneWidget);
      expect(between, lessThan(badgeWidth(tester)));
      expect(between, greaterThan(0));
    });

    testWidgets('keeps the last count while it shrinks away, then drops '
        'out', (tester) async {
      await open(tester, [
        _printer(1, [_task(1, left: -5)]),
      ]);
      final full = badgeWidth(tester);

      await change(tester, [
        _printer(1, [_task(1, left: 100)]),
      ]);

      expect(find.text(pl.maintenanceDueBadge(1)), findsOneWidget);
      expect(badgeWidth(tester), inExclusiveRange(0, full));
      await tester.pumpAndSettle();
      expect(badge(), findsNothing);
    });

    testWidgets('says nothing to a reader while it leaves', (tester) async {
      await open(tester, [
        _printer(1, [_task(1, left: -5)]),
      ]);
      ExcludeSemantics around() => tester.widget<ExcludeSemantics>(
        find
            .ancestor(of: badge(), matching: find.byType(ExcludeSemantics))
            .first,
      );
      expect(around().excluding, isFalse);

      await change(tester, [
        _printer(1, [_task(1, left: 100)]),
      ]);

      expect(around().excluding, isTrue);
      await tester.pumpAndSettle();
    });

    testWidgets('rolls its count when another task falls due', (tester) async {
      await open(tester, [
        _printer(1, [_task(1, left: -5), _task(2, left: 5)]),
      ]);
      expect(
        tester.widget<Text>(find.text(pl.maintenanceDueBadge(1))).textSpan,
        isNull,
      );

      await change(tester, [
        _printer(1, [_task(1, left: -5), _task(2, left: -1)]),
      ]);

      expect(
        tester.widget<Text>(find.text(pl.maintenanceDueBadge(2))).textSpan,
        isA<TextSpan>(),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('is there at once on a screen that opens with something due', (
      tester,
    ) async {
      await open(tester, [
        _printer(1, [_task(1, left: -5)]),
      ], settle: false);
      await tester.pump();
      final first = badgeWidth(tester);
      await tester.pumpAndSettle();

      expect(badgeWidth(tester), first);
    });

    testWidgets('is instant where animations are off', (tester) async {
      await open(tester, [
        _printer(1, [_task(1, left: 5)]),
      ], reduced: true);

      await change(tester, [
        _printer(1, [_task(1, left: -5)]),
      ], const Duration(milliseconds: 1));
      final oneFrame = badgeWidth(tester);
      await tester.pumpAndSettle();

      expect(oneFrame, badgeWidth(tester));
    });
  });

  group("a printer's hours", () {
    testWidgets('roll the digits that changed', (tester) async {
      await open(tester, [
        _printer(1, [_task(1, left: 50)], hours: 100),
      ]);

      await change(tester, [
        _printer(1, [_task(1, left: 40)], hours: 110),
      ]);

      final line = find.textContaining(pl.maintenanceTotalHours(110));
      final changed = [
        for (final c in rollingDiff(
          pl.maintenanceTotalHours(100),
          pl.maintenanceTotalHours(110),
        ))
          c.index,
      ];
      expect(changed, hasLength(1));
      expect(held(tester, line), changed);
      await tester.pumpAndSettle();
    });
  });

  group('a printer section', () {
    final two = [
      _printer(1, [_task(1, left: 50), _task(2, left: 20), _task(3, left: 80)]),
      _printer(2, [_task(4, left: 30)]),
    ];

    Finder rows() => byLogId('maintenance.task');

    Finder toggle(int place) => byLogId('maintenance.printer_toggle').at(place);

    /// The printer's card: the container that clips its header and rows.
    double cardHeight(WidgetTester tester, int place) => tester
        .getSize(
          find
              .ancestor(
                of: toggle(place),
                matching: find.byWidgetPredicate(
                  (w) => w is Container && w.clipBehavior == Clip.antiAlias,
                ),
              )
              .first,
        )
        .height;

    testWidgets('opens by growing, and its rows follow one after another', (
      tester,
    ) async {
      await open(tester, two);
      expect(rows(), findsNothing);
      final closed = cardHeight(tester, 0);

      await tester.tap(toggle(0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final between = cardHeight(tester, 0);
      expect(rows(), findsWidgets);
      // The chevron turns on the app's timing, not a number of its own.
      final chevron = tester.widget<AnimatedRotation>(
        find.byType(AnimatedRotation).first,
      );
      expect(chevron.duration, DashMotion.value);
      expect(chevron.curve, DashMotion.curve);
      // The most urgent row (task 2) has started, the least (task 3) is
      // waiting its turn: the rise's own `Opacity`, the first under its key.
      double rise(int task) => tester
          .widget<Opacity>(
            find
                .descendant(
                  of: find.byKey(ValueKey('maintenance_item_$task')),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      expect(rise(2), greaterThan(rise(3)));
      await tester.pumpAndSettle();
      final opened = cardHeight(tester, 0);

      expect(between, greaterThan(closed));
      expect(between, lessThan(opened));
    });

    testWidgets('closes with its rows on screen until they are gone, and then '
        'they are not', (tester) async {
      await open(tester, two);
      await tester.tap(toggle(0));
      await tester.pumpAndSettle();
      final opened = cardHeight(tester, 0);

      await tester.tap(toggle(0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      expect(rows(), findsWidgets, reason: 'still leaving');
      expect(cardHeight(tester, 0), lessThan(opened));
      await tester.pumpAndSettle();
      expect(rows(), findsNothing);
    });

    testWidgets('a lone printer is open from the first frame, rows in place', (
      tester,
    ) async {
      await open(tester, [
        _printer(1, [_task(1, left: 50), _task(2, left: 20)]),
      ], settle: false);
      await tester.pump();

      expect(rows(), findsNWidgets(2));
      // Not on its way in: the first `Opacity` under a row's key is the rise's
      // while one plays, and the task's own (1.0 unless muted) when it does not.
      for (final task in [1, 2]) {
        expect(
          tester
              .widget<Opacity>(
                find
                    .descendant(
                      of: find.byKey(ValueKey('maintenance_item_$task')),
                      matching: find.byType(Opacity),
                    )
                    .first,
              )
              .opacity,
          1,
          reason: 'task $task',
        );
      }
      await tester.pumpAndSettle();
    });

    testWidgets('a task that arrives in a section opened long ago is simply '
        'there', (tester) async {
      await open(tester, two);
      await tester.tap(toggle(0));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));

      await change(tester, [
        _printer(1, [
          _task(1, left: 50),
          _task(2, left: 20),
          _task(3, left: 80),
          _task(9, left: 70),
        ]),
        two.last,
      ], const Duration(milliseconds: 50));

      expect(
        tester
            .widget<Opacity>(
              find
                  .descendant(
                    of: find.byKey(const ValueKey('maintenance_item_9')),
                    matching: find.byType(Opacity),
                  )
                  .first,
            )
            .opacity,
        1,
      );
      await tester.pumpAndSettle();
    });

    testWidgets('opens at once where animations are off', (tester) async {
      await open(tester, two, reduced: true);
      final closed = cardHeight(tester, 0);

      await tester.tap(toggle(0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));

      expect(rows(), findsWidgets);
      expect(
        tester
            .widget<AnimatedRotation>(find.byType(AnimatedRotation).first)
            .duration,
        Duration.zero,
      );
      expect(cardHeight(tester, 0), greaterThan(closed));
      final oneFrame = cardHeight(tester, 0);
      await tester.pumpAndSettle();
      expect(cardHeight(tester, 0), oneFrame);
    });
  });

  group('the first screenful', () {
    final two = [
      _printer(1, [_task(1, left: 50)]),
      _printer(2, [_task(2, left: 20)]),
    ];

    Finder section(int id) => find.byKey(ValueKey('maintenance_printer_$id'));

    Finder fading(int id) =>
        find.descendant(of: section(id), matching: find.byType(Opacity));

    testWidgets('rises one printer after another, then stands still', (
      tester,
    ) async {
      await open(tester, two, settle: false);
      // One frame for the printers to arrive, then a little of the rise.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      double rise(int id) => tester.widget<Opacity>(fading(id).first).opacity;
      expect(
        rise(1),
        greaterThan(rise(2)),
        reason: 'the second waits its turn',
      );
      await tester.pumpAndSettle();
      expect(fading(1), findsNothing);
      expect(fading(2), findsNothing);
    });

    for (final (away, replays) in [
      (const Duration(seconds: 10), false),
      (const Duration(seconds: 30), true),
    ]) {
      testWidgets('a tab left for ${away.inSeconds} s '
          '${replays ? 'rises again' : 'stays as it was'} when it returns', (
        tester,
      ) async {
        var now = DateTime(2026, 12, 21, 12);
        Future<void> show(bool shown) => withClock(
          Clock(() => now),
          () => open(tester, two, shown: shown, settle: false),
        );
        // The overview is loaded before the tab is built, as in the shell.
        await open(tester, two, shown: false, mounted: false);
        await show(true);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(fading(1), findsWidgets, reason: 'the first entrance');
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 2));
        expect(fading(1), findsNothing);

        await show(false);
        now = now.add(away);
        await show(true);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(fading(1), replays ? findsWidgets : findsNothing);
        await tester.pumpAndSettle();
        expect(fading(1), findsNothing);
      });
    }

    testWidgets('a tab built hidden with its data opens the window when it is '
        'shown, not while it waits', (tester) async {
      // The overview is already loaded when the hidden tab is first built.
      await open(tester, two, shown: false, mounted: false);
      await open(tester, two, shown: false);
      await tester.pump(const Duration(seconds: 2));
      await open(tester, two, shown: true);

      await change(tester, [
        ...two,
        _printer(3, [_task(3, left: 10)]),
      ], const Duration(milliseconds: 50));

      expect(
        fading(3),
        findsWidgets,
        reason: 'the window was shut by a timer that ran while hidden',
      );
      await tester.pumpAndSettle();
    });

    testWidgets('does not play for a printer that arrives later', (
      tester,
    ) async {
      await open(tester, two);
      await tester.pump(const Duration(seconds: 2));

      await change(tester, [
        ...two,
        _printer(3, [_task(3, left: 10)]),
      ], const Duration(milliseconds: 50));

      expect(section(3), findsOneWidget);
      expect(fading(3), findsNothing);
      await tester.pumpAndSettle();
    });

    testWidgets('a refresh that puts another printer first keeps each printer '
        'open or closed as it was', (tester) async {
      await open(tester, two);
      await tester.tap(byLogId('maintenance.printer_toggle').first);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('maintenance_item_1')), findsOneWidget);

      await change(tester, [
        _printer(9, [_task(9, left: 10)]),
        _printer(1, [_task(1, left: 49)]),
        two.last,
      ]);

      // Printer 1 moved to second place and is still open; the new first one
      // is closed, and has not taken printer 1's place in the open state.
      expect(find.byKey(const ValueKey('maintenance_item_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('maintenance_item_9')), findsNothing);
      await tester.pumpAndSettle();
    });

    testWidgets('each row is keyed by its task on the rise itself, so a read '
        'inside the window does not hand a shifted row another place\'s '
        'rise', (tester) async {
      await open(tester, [
        _printer(1, [_task(1, left: 50), _task(2, left: 20)]),
      ]);

      for (final id in [1, 2]) {
        expect(
          find.byWidgetPredicate(
            (w) => w is DashRiseIn && w.key == ValueKey('maintenance_item_$id'),
          ),
          findsOneWidget,
          reason: 'task $id',
        );
      }
    });
  });

  group('at a large text size', () {
    for (final scale in testTextScales) {
      testWidgets('a task falling due, the badge and an opening section lay '
          'out all through the change at $scale', (tester) async {
        Future<void> frames() async {
          for (var ms = 0; ms <= 600; ms += 100) {
            await tester.pump(const Duration(milliseconds: 100));
            expect(tester.takeException(), isNull, reason: '$ms ms in');
          }
        }

        await open(tester, [
          _printer(1, [_task(1, left: 5), _task(2, left: 50)]),
          _printer(2, [_task(3, left: 30)]),
        ], scale: scale);

        await tester.tap(byLogId('maintenance.printer_toggle').first);
        await tester.pump();
        await frames();

        await change(tester, [
          _printer(1, [_task(1, left: -5), _task(2, left: 50)], hours: 111),
          _printer(2, [_task(3, left: 30)]),
        ]);
        await frames();

        await tester.tap(byLogId('maintenance.printer_toggle').first);
        await tester.pump();
        await frames();
        await tester.pumpAndSettle();
      });
    }
  });
}
