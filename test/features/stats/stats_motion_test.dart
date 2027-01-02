import 'dart:async';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/format/datetime_format.dart';
import 'package:bambuddy_mobile/core/models/archive_slim.dart';
import 'package:bambuddy_mobile/core/models/archive_stats.dart';
import 'package:bambuddy_mobile/core/models/failure_analysis.dart';
import 'package:bambuddy_mobile/core/models/supplier.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/features/common/progress_ring.dart';
import 'package:bambuddy_mobile/features/common/section_card.dart';
import 'package:bambuddy_mobile/features/stats/stats_computed.dart';
import 'package:bambuddy_mobile/features/stats/stats_heat_grid.dart';
import 'package:bambuddy_mobile/features/stats/stats_motion.dart';
import 'package:bambuddy_mobile/features/stats/stats_providers.dart';
import 'package:bambuddy_mobile/features/stats/stats_sections.dart';
import 'package:bambuddy_mobile/features/stats/statistics_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

/// What the statistics screen does when its numbers change or a card is shown
/// for the first time: the figures roll, a range keeps the old figures on
/// screen while the new ones load and then moves to them, the rings, bars,
/// lines and donuts draw themselves once, and none of it where the system
/// turned animations off.

ArchiveStats _stats({
  int total = 100,
  int ok = 90,
  int failed = 10,
  double accuracy = 96,
}) => ArchiveStats(
  totalPrints: total,
  successfulPrints: ok,
  failedPrints: failed,
  totalPrintTimeHours: 62.5,
  totalFilamentGrams: 920,
  totalCost: 14.2,
  averageTimeAccuracy: accuracy,
);

/// A dozen days of prints on three printers, in three materials.
List<ArchiveSlim> _slim({bool heavyFirst = false}) => [
  for (var day = 1; day <= 12; day++)
    ArchiveSlim.fromJson({
      'status': 'completed',
      'created_at': '2026-06-${day.toString().padLeft(2, '0')}T10:00:00',
      'actual_time_seconds': 3600 * (1 + day % 4),
      // Printer 1 takes most of the filament in the skewed list, so the bars of
      // the other two get shorter when it replaces the even one.
      'filament_used_grams':
          (40.0 + day * 5) * (heavyFirst && day % 3 == 1 ? 12 : 1),
      'filament_type': const ['PLA', 'PETG', 'ABS'][day % 3],
      'filament_color': const ['#0acc38', '#91202b', '#2255cc'][day % 3],
      'cost': 1.5,
      'printer_id': 1 + day % 3,
    }),
];

/// The fixtures of one range, and a gate to hold a load back.
final _byRange = <StatsRange, ArchiveStats>{};
final _slimByRange = <StatsRange, List<ArchiveSlim>>{};
final _suppliers = <StatsRange, List<SupplierStats>>{};
Completer<void>? _hold;
bool _failing = false;
bool _slimFailing = false;
int _slimReads = 0;

SupplierStats _supplier(String name, double consumed) => SupplierStats(
  supplierId: name.codeUnitAt(0),
  supplierName: name,
  consumedGrams: consumed,
);

class _Stats extends StatsNotifier {
  @override
  Future<ArchiveStats> build() async {
    final range = ref.watch(statsFilterProvider).range;
    await _hold?.future;
    if (_failing) throw const ApiException(AppErrorCode.serverUnreachable);
    return _byRange[range]!;
  }

  // The real one asks the repository, which is not there.
  @override
  Future<void> refresh() async {
    state = const AsyncLoading<ArchiveStats>();
    await Future<void>.delayed(const Duration(milliseconds: 1000));
    _failing = false;
    state = AsyncData(_byRange[ref.read(statsFilterProvider).range]!);
  }
}

Future<List<ArchiveSlim>> _slimOf(Ref ref) async {
  _slimReads++;
  final failing = _slimFailing;
  final range = ref.watch(statsFilterProvider).range;
  await _hold?.future;
  if (failing) throw const ApiException(AppErrorCode.serverUnreachable);
  return _slimByRange[range]!;
}

class _NoFailures extends FailureAnalysisNotifier {
  @override
  Future<FailureAnalysis> build() async =>
      const FailureAnalysis(totalPrints: 40, periodDays: 30);
}

void main() {
  setUp(() {
    _byRange
      ..clear()
      ..[StatsRange.allTime] = _stats()
      ..[StatsRange.last7Days] = _stats(
        total: 214,
        ok: 50,
        failed: 50,
        accuracy: 70,
      );
    _slimByRange
      ..clear()
      ..[StatsRange.allTime] = _slim()
      ..[StatsRange.last7Days] = _slim(heavyFirst: true);
    _hold = null;
    _failing = false;
    _slimFailing = false;
    _slimReads = 0;
    _suppliers.clear();
    // The stats requests carry the device's time zone, asked over this channel.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('page.codeberg.morganmlgman.bambuddy/clock'),
          (call) async => null,
        );
  });

  Future<void> open(
    WidgetTester tester, {
    bool reduced = false,
    bool settle = true,
    Size window = const Size(411, 9000),
    double scale = 1,
  }) async {
    useLogicalWindow(tester, window);
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          statsProvider.overrideWith(_Stats.new),
          archiveSlimProvider.overrideWith(_slimOf),
          failureAnalysisProvider.overrideWith(_NoFailures.new),
          supplierStatsProvider.overrideWith(
            (ref) async =>
                _suppliers[ref.watch(statsFilterProvider).range] ?? const [],
          ),
          materialNumberStatsProvider.overrideWith((ref) async => const []),
          statsUsersProvider.overrideWith((ref) async => const []),
          livePrinterNamesProvider.overrideWith(
            (ref) async => const {1: 'X1 Carbon', 2: 'P1S', 3: 'A1 mini'},
          ),
          noServerProfileOverride,
        ],
        child: plApp(
          const StatisticsScreen(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: reduced,
              textScaler: TextScaler.linear(scale),
            ),
            child: child!,
          ),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(StatisticsScreen)));

  /// Another range, with its load held back until [release] is called.
  Future<void> switchRange(WidgetTester tester, {bool hold = false}) async {
    if (hold) _hold = Completer<void>();
    container(
      tester,
    ).read(statsFilterProvider.notifier).setRange(StatsRange.last7Days);
    await tester.pump();
  }

  Future<void> release(WidgetTester tester) async {
    _hold!.complete();
    _hold = null;
    await tester.pump();
  }

  /// The places of the characters of the one text at [line] that a roll holds
  /// back to draw moving (the rest are the real text, standing still).
  List<int> held(WidgetTester tester, Finder line) {
    final span = tester.widget<Text>(line).textSpan as TextSpan;
    return [
      for (final (i, c) in span.children!.cast<TextSpan>().indexed)
        if (c.style?.color == const Color(0x00000000)) i,
    ];
  }

  /// A figure of the overview card, which the page repeats elsewhere.
  Finder figure(String text) => find.descendant(
    of: find.byKey(const ValueKey('stats_card_overview')),
    matching: find.text(text),
  );

  List<ProgressRingPainter> rings(WidgetTester tester) => [
    for (final c in tester.widgetList<CustomPaint>(find.byType(CustomPaint)))
      if (c.painter is ProgressRingPainter) c.painter! as ProgressRingPainter,
  ];

  group('a new range', () {
    testWidgets('keeps the old figures on screen while the new ones load, '
        'and says that it is loading', (tester) async {
      await open(tester);
      final barsBefore = find.byType(LinearProgressIndicator).evaluate().length;

      await switchRange(tester, hold: true);
      await tester.pump(const Duration(milliseconds: 50));

      expect(figure('100'), findsOneWidget);
      expect(find.byType(DashLoading), findsNothing);
      expect(
        find.byType(LinearProgressIndicator).evaluate().length,
        barsBefore + 1,
      );

      await release(tester);
      await tester.pumpAndSettle();
      expect(figure('214'), findsOneWidget);
      expect(
        find.byType(LinearProgressIndicator).evaluate().length,
        barsBefore,
      );
    });

    testWidgets('rolls only the digits of a figure that changed', (
      tester,
    ) async {
      await open(tester);
      await switchRange(tester);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      final changed = [for (final c in rollingDiff('100', '214')) c.index];
      expect(changed, isNotEmpty);
      expect(held(tester, figure('214')), changed);
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(figure('214')).data, isNotNull);
    });

    testWidgets('is a plain change where animations are off', (tester) async {
      await open(tester, reduced: true);
      await switchRange(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));

      expect(tester.widget<Text>(figure('214')).textSpan, isNull);
      expect(rings(tester).first.value, closeTo(0.5, 1e-9));
    });

    testWidgets('moves the success ring from where it is, and changes its '
        'colour with it', (tester) async {
      await open(tester);
      final before = rings(tester).first;
      expect(before.value, closeTo(0.9, 1e-9));

      await switchRange(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      final mid = rings(tester).first;

      expect(mid.value, lessThan(0.9));
      expect(mid.value, greaterThan(0.5));
      await tester.pumpAndSettle();
      final after = rings(tester).first;
      expect(after.value, closeTo(0.5, 1e-9));
      expect(after.color, isNot(before.color));
      // Over a tint, not in one step: neither where it began nor where it ends.
      expect(mid.color, isNot(before.color));
      expect(mid.color, isNot(after.color));
    });

    testWidgets('a pull to refresh keeps the cards in place', (tester) async {
      await open(tester, window: const Size(411, 800));
      final bars = find.byType(LinearProgressIndicator).evaluate().length;

      // Riverpod calls a pull a reload too; the pull has its own indicator.
      await tester.fling(
        find.byType(ListView).first,
        const Offset(0, 300),
        1000,
      );
      await tester.pump();
      // The indicator slides in first; the refresh starts when it is down.
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        container(tester).read(statsProvider).isLoading,
        isTrue,
        reason: 'the refresh is under way',
      );

      expect(find.byType(LinearProgressIndicator).evaluate().length, bars);
      expect(find.byType(DashLoading), findsNothing);
      expect(figure('100'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('a failed load asked again shows the spinner, not a bar over '
        'the failure', (tester) async {
      _failing = true;
      await open(tester);
      expect(find.text(pl.retry), findsOneWidget);

      await tester.tap(find.text(pl.retry));
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(DashLoading), findsOneWidget);
      await tester.pumpAndSettle();
      expect(figure('100'), findsOneWidget);
    });

    testWidgets('an empty archive does not ask for the list behind the '
        'computed cards', (tester) async {
      _byRange[StatsRange.allTime] = _stats(total: 0, ok: 0, failed: 0);
      await open(tester);

      expect(find.text(pl.statsEmpty), findsOneWidget);
      expect(_slimReads, 0);
    });

    testWidgets('a range whose figures fail to load does not keep the list '
        'behind the computed cards alive', (tester) async {
      await open(tester);
      expect(container(tester).exists(archiveSlimProvider), isTrue);

      _failing = true;
      await switchRange(tester);
      await tester.pumpAndSettle();

      expect(find.text(pl.retry), findsOneWidget);
      expect(container(tester).exists(archiveSlimProvider), isFalse);
    });

    testWidgets('a range asked for after the computed cards failed shows '
        'them loading, not the old failure', (tester) async {
      _slimFailing = true;
      await open(tester);
      expect(find.byType(DashLoading), findsNothing);

      _slimFailing = false;
      await switchRange(tester, hold: true);
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(DashLoading), findsOneWidget);

      await release(tester);
      await tester.pumpAndSettle();
      expect(find.text(pl.statsByPrinter), findsOneWidget);
    });

    testWidgets('a failed load invalidated from elsewhere shows the spinner', (
      tester,
    ) async {
      _failing = true;
      await open(tester);
      expect(find.text(pl.retry), findsOneWidget);

      _failing = false;
      _hold = Completer<void>();
      container(tester).invalidate(statsProvider);
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(DashLoading), findsOneWidget);
      await release(tester);
      await tester.pumpAndSettle();
      expect(figure('100'), findsOneWidget);
    });

    testWidgets('a refresh of the list after it failed shows it loading, not '
        'the old failure', (tester) async {
      _slimFailing = true;
      await open(tester);
      expect(find.byType(DashLoading), findsNothing);

      _slimFailing = false;
      _hold = Completer<void>();
      container(tester).invalidate(archiveSlimProvider);
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(DashLoading), findsOneWidget);

      await release(tester);
      await tester.pumpAndSettle();
      expect(find.text(pl.statsByPrinter), findsOneWidget);
    });

    testWidgets('figures invalidated from elsewhere (the print log, a filament '
        'edit) are shown loading by the thin bar', (tester) async {
      await open(tester);
      final bars = find.byType(LinearProgressIndicator).evaluate().length;

      _hold = Completer<void>();
      container(tester).invalidate(statsProvider);
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(LinearProgressIndicator).evaluate().length, bars + 1);
      expect(figure('100'), findsOneWidget);
      await release(tester);
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator).evaluate().length, bars);
    });

    testWidgets('the list behind the computed cards still loading after a '
        'refresh is shown by the thin bar', (tester) async {
      await open(tester);
      final bars = find.byType(LinearProgressIndicator).evaluate().length;

      _hold = Completer<void>();
      container(tester).invalidate(archiveSlimProvider);
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(LinearProgressIndicator).evaluate().length, bars + 1);
      expect(find.byType(DashLoading), findsNothing);
      await release(tester);
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator).evaluate().length, bars);
    });

    testWidgets('a pull on a failed load keeps the failure under the pull '
        'indicator, not a second spinner', (tester) async {
      _failing = true;
      await open(tester, window: const Size(411, 800));

      await tester.fling(
        find.byType(Scrollable).first,
        const Offset(0, 300),
        1000,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(container(tester).read(statsProvider).isLoading, isTrue);
      expect(find.byType(DashLoading), findsNothing);
      expect(find.text(pl.retry), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('a supplier that moves up when another drops out moves its '
        'bar from where it was', (tester) async {
      _suppliers[StatsRange.allTime] = [
        _supplier('Alpha', 1000),
        _supplier('Beta', 500),
      ];
      _suppliers[StatsRange.last7Days] = [_supplier('Beta', 500)];
      await open(tester);
      double? betaBar() => tester
          .widget<LinearProgressIndicator>(
            find
                .descendant(
                  of: find.ancestor(
                    of: find.text('Beta'),
                    matching: find.byType(BarList),
                  ),
                  matching: find.byType(LinearProgressIndicator),
                )
                .first,
          )
          .value;
      expect(betaBar(), 0.5);

      await switchRange(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(betaBar(), allOf(greaterThan(0.5), lessThan(1)));
      await tester.pumpAndSettle();
      expect(betaBar(), 1);
    });

    testWidgets('moves the bars of a list from where they are', (tester) async {
      await open(tester);
      final list = find.byType(BarList).first;
      List<double> values() => [
        for (final b in tester.widgetList<LinearProgressIndicator>(
          find.descendant(
            of: list,
            matching: find.byType(LinearProgressIndicator),
          ),
        ))
          b.value!,
      ];
      final before = values();
      expect(before, hasLength(3));
      expect(before.first, 1);

      await switchRange(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      final mid = values();
      await tester.pumpAndSettle();
      final after = values();

      expect(after.last, lessThan(before.last));
      expect(mid.last, lessThan(before.last));
      expect(mid.last, greaterThan(after.last));
    });
  });

  group('the first showing', () {
    testWidgets('lets the first cards rise one after another, then stand '
        'still', (tester) async {
      await open(tester, settle: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      double rise(String id) => tester
          .widget<Opacity>(
            find
                .descendant(
                  of: find.byKey(ValueKey('stats_card_$id')),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      expect(rise('overview'), greaterThan(rise('rates')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('stats_card_overview')),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
    });

    testWidgets('the success ring stands at its value from the first frame', (
      tester,
    ) async {
      await open(tester, settle: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(rings(tester).first.value, closeTo(0.9, 1e-9));
      await tester.pumpAndSettle();
    });

    testWidgets('the rows of a bar list rise, and each bar grows once its row '
        'is there', (tester) async {
      await open(tester, settle: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final list = find.byType(BarList).first;
      double? value() => tester
          .widget<LinearProgressIndicator>(
            find
                .descendant(
                  of: list,
                  matching: find.byType(LinearProgressIndicator),
                )
                .first,
          )
          .value;
      expect(value(), 0);
      expect(
        find.descendant(of: list, matching: find.byType(Opacity)),
        findsWidgets,
      );

      // The bar starts once its row has risen: a first step for the timer, a
      // second for the frames that follow it.
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 200));
      expect(value(), allOf(greaterThan(0), lessThan(1)));
      await tester.pumpAndSettle();
      expect(value(), 1);
      expect(
        find.descendant(of: list, matching: find.byType(Opacity)),
        findsNothing,
      );
    });

    testWidgets('is not played where animations are off', (tester) async {
      await open(tester, reduced: true, settle: false);
      await tester.pump();
      await tester.pump();

      final list = find.byType(BarList).first;
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find
                  .descendant(
                    of: list,
                    matching: find.byType(LinearProgressIndicator),
                  )
                  .first,
            )
            .value,
        1,
      );
      expect(
        find.descendant(of: list, matching: find.byType(Opacity)),
        findsNothing,
      );
      for (final r in find.byType(StatsRevealIn).evaluate()) {
        final clip = tester.widget<ClipPath>(
          find.descendant(
            of: find.byWidget(r.widget),
            matching: find.byType(ClipPath),
          ),
        );
        expect(clip.clipBehavior, Clip.none);
      }
    });
  });

  group('a line and a donut', () {
    Finder reveal(String idStart) => find.byWidgetPredicate(
      (w) => w is StatsRevealIn && w.id.startsWith(idStart),
    );

    ClipPath clipOf(WidgetTester tester, Finder reveal) =>
        tester.widget<ClipPath>(
          find.descendant(of: reveal, matching: find.byType(ClipPath)),
        );

    /// Whether the clip lets through the point at [fx], [fy] of the box.
    bool shows(WidgetTester tester, Finder reveal, double fx, double fy) {
      final size = tester.getSize(reveal);
      return clipOf(tester, reveal).clipper!
          .getClip(size)
          .contains(Offset(size.width * fx, size.height * fy));
    }

    Future<void> scrollTo(WidgetTester tester, Finder target) =>
        tester.dragUntilVisible(
          target,
          find.byType(Scrollable).first,
          const Offset(0, -300),
        );

    testWidgets('a line is drawn from the left, and once it is drawn it is '
        'there', (tester) async {
      await open(tester, window: const Size(411, 900));
      await scrollTo(tester, reveal('over_time'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final line = reveal('over_time').first;
      expect(shows(tester, line, 0.02, 0.5), isTrue);
      expect(shows(tester, line, 0.98, 0.5), isFalse);

      await tester.pumpAndSettle();
      expect(clipOf(tester, line).clipBehavior, Clip.none);
    });

    testWidgets('a line that is built again after it scrolled away is not '
        'drawn again', (tester) async {
      await open(tester, window: const Size(411, 900));
      await scrollTo(tester, reveal('over_time'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 6000));
      await tester.pumpAndSettle();
      expect(reveal('over_time'), findsNothing);

      await scrollTo(tester, reveal('over_time'));
      await tester.pump();

      expect(clipOf(tester, reveal('over_time').first).clipBehavior, Clip.none);
    });

    testWidgets('a donut is drawn clockwise from twelve o\'clock', (
      tester,
    ) async {
      await open(tester, window: const Size(411, 900));
      await scrollTo(tester, reveal('by_material'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final ring = reveal('by_material');
      expect(
        shows(tester, ring, 0.75, 0.25),
        isTrue,
        reason: 'top right first',
      );
      expect(
        shows(tester, ring, 0.25, 0.75),
        isFalse,
        reason: 'bottom left last',
      );
      await tester.pumpAndSettle();
      expect(clipOf(tester, ring).clipBehavior, Clip.none);
    });

    testWidgets('switching what the donut counts rolls its legend', (
      tester,
    ) async {
      await open(tester);
      final card = find.ancestor(
        of: find.text(pl.statsByMaterialTitle),
        matching: find.byType(SectionCard),
      );
      await tester.tap(
        find.descendant(of: card, matching: find.text(pl.statsMetricPrints)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      // The legend's figures read "value · share"; those that changed are
      // drawn rolling, with the changed characters held back.
      final rolling = [
        for (final t in tester.widgetList<Text>(
          find.descendant(of: card, matching: find.textContaining(' · ')),
        ))
          if (t.textSpan case final TextSpan span)
            if (span.children?.any(
                  (c) => c is TextSpan && c.style?.color == Colors.transparent,
                ) ==
                true)
              t,
      ];
      expect(rolling, isNotEmpty);
      // A material's name never rolls, whatever swaps places.
      for (final name in ['PLA', 'PETG', 'ABS']) {
        for (final t in tester.widgetList<Text>(
          find.descendant(of: card, matching: find.text(name)),
        )) {
          expect(t.textSpan, isNull, reason: name);
        }
      }
      await tester.pumpAndSettle();
    });
  });

  for (final scale in testTextScales) {
    testWidgets(
      'the screen lays out mid-animation and settled at $scale text',
      (tester) async {
        await open(tester, scale: scale, settle: false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull);

        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(HeatGrid), findsOneWidget);
      },
    );
  }

  group('the activity heatmap', () {
    HeatPainter painter(WidgetTester tester) => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.painter)
        .whereType<HeatPainter>()
        .single;

    testWidgets('pops its cells in along a diagonal, once', (tester) async {
      await open(tester, settle: false);
      // The list behind the card is asked for once the page has a body.
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(painter(tester).wave.value, allOf(greaterThan(0), lessThan(1)));
      await tester.pumpAndSettle();
      expect(painter(tester).wave.value, 1);
    });

    testWidgets('is there at once where animations are off', (tester) async {
      await open(tester, reduced: true, settle: false);
      await tester.pump();
      await tester.pump();

      expect(painter(tester).wave.value, 1);
    });
  });

  group('GrowingBar', () {
    Widget bar({required bool reduced}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: const GrowingBar(
          value: 0.8,
          height: 8,
          grow: true,
          delay: Duration(milliseconds: 250),
        ),
      ),
    );

    double? shown(WidgetTester tester) => tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
        .value;

    testWidgets('waits for its row, then grows', (tester) async {
      await tester.pumpWidget(bar(reduced: false));
      await tester.pump(const Duration(milliseconds: 100));
      expect(shown(tester), 0);

      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 150));
      expect(shown(tester), allOf(greaterThan(0), lessThan(0.8)));
      await tester.pumpAndSettle();
      expect(shown(tester), 0.8);
    });

    testWidgets('goes to its value at once if the system turns animations off '
        'while it grows', (tester) async {
      await tester.pumpWidget(bar(reduced: false));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));
      expect(shown(tester), allOf(greaterThan(0), lessThan(0.8)));

      await tester.pumpWidget(bar(reduced: true));
      await tester.pump();

      expect(shown(tester), 0.8);
      await tester.pumpAndSettle();
    });

    testWidgets('goes to its value at once if the system turns animations off '
        'while it waits', (tester) async {
      await tester.pumpWidget(bar(reduced: false));
      await tester.pump(const Duration(milliseconds: 50));
      expect(shown(tester), 0);

      await tester.pumpWidget(bar(reduced: true));
      await tester.pump();

      expect(shown(tester), 0.8);
      await tester.pumpAndSettle();
    });
  });

  group('StatsRevealIn', () {
    Widget app({required bool reduced}) => StatsMotionScope(
      motion: StatsMotion(),
      child: MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: const StatsRevealIn(
            id: 'r',
            reveal: StatsReveal.fromLeft,
            child: SizedBox(width: 100, height: 40),
          ),
        ),
      ),
    );

    Clip clip(WidgetTester tester) => tester
        .widget<ClipPath>(
          find.descendant(
            of: find.byType(StatsRevealIn),
            matching: find.byType(ClipPath),
          ),
        )
        .clipBehavior;

    testWidgets('shows everything at once if the system turns animations off '
        'mid-reveal', (tester) async {
      await tester.pumpWidget(app(reduced: false));
      await tester.pump(const Duration(milliseconds: 200));
      expect(clip(tester), Clip.hardEdge);

      await tester.pumpWidget(app(reduced: true));
      await tester.pump();

      expect(clip(tester), Clip.none);
      await tester.pumpAndSettle();
    });
  });

  group('HeatGrid', () {
    const grey = Color(0xFF777777);
    const green = Color(0xFF00CC00);

    Widget grid(List<Color> colors, {int weeks = 2}) => StatsMotionScope(
      motion: StatsMotion(),
      child: MaterialApp(
        home: HeatGrid(
          id: 'g',
          weeks: weeks,
          cell: 10,
          pitch: 13,
          colors: colors,
        ),
      ),
    );

    HeatPainter painter(WidgetTester tester) => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.painter)
        .whereType<HeatPainter>()
        .single;

    testWidgets('a new colour of the same grid fades in', (tester) async {
      await tester.pumpWidget(grid(List.filled(14, grey)));
      await tester.pumpAndSettle();

      await tester.pumpWidget(grid([green, ...List.filled(13, grey)]));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final p = painter(tester);
      expect(p.tint.value, allOf(greaterThan(0), lessThan(1)));
      expect(p.from.first, grey);
      expect(p.to.first, green);
      await tester.pumpAndSettle();
      expect(painter(tester).tint.value, 1);
    });

    testWidgets('goes still at once if the system turns animations off '
        'mid-wave', (tester) async {
      Widget app({required bool reduced}) => StatsMotionScope(
        motion: StatsMotion(),
        child: MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: HeatGrid(
              id: 'g',
              weeks: 2,
              cell: 10,
              pitch: 13,
              colors: List.filled(14, grey),
            ),
          ),
        ),
      );
      await tester.pumpWidget(app(reduced: false));
      await tester.pump(const Duration(milliseconds: 200));
      expect(painter(tester).wave.value, lessThan(1));

      await tester.pumpWidget(app(reduced: true));
      await tester.pump();

      expect(painter(tester).wave.value, 1);
      await tester.pumpAndSettle();
    });

    testWidgets('the same number of cells in another number of weeks is '
        'another grid', (tester) async {
      await tester.pumpWidget(grid(List.filled(14, grey)));
      await tester.pumpAndSettle();

      await tester.pumpWidget(grid(List.filled(14, green), weeks: 1));
      await tester.pump();

      final p = painter(tester);
      expect(p.tint.value, 1);
      expect(p.from, p.to);
    });

    testWidgets('a grid of another shape replaces the old one at once', (
      tester,
    ) async {
      await tester.pumpWidget(grid(List.filled(14, grey)));
      await tester.pumpAndSettle();

      await tester.pumpWidget(grid(List.filled(21, green), weeks: 3));
      await tester.pump();

      final p = painter(tester);
      expect(p.tint.value, 1);
      expect(p.from, p.to);
      expect(p.to, hasLength(21));
    });
  });

  group('the bar charts', () {
    Widget card(
      StatsComputed data, {
      bool reduced = false,
      StatsMotion? motion,
    }) => StatsMotionScope(
      motion: motion ?? StatsMotion(),
      child: plApp(
        Scaffold(
          body: Builder(
            builder: (context) =>
                HabitsCard(data: data, fmt: DateTimeFormats.of(context)),
          ),
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: child!,
        ),
      ),
    );

    StatsComputed fixture({bool heavy = false}) =>
        StatsComputed.from(_slim(heavyFirst: heavy));

    BarChartData chart(WidgetTester tester) =>
        tester.widget<BarChart>(find.byType(BarChart)).data;

    List<double> heights(WidgetTester tester) => [
      for (final g in chart(tester).barGroups) g.barRods.single.toY,
    ];

    double top(WidgetTester tester) => chart(tester).maxY;

    Future<void> tapMetric(WidgetTester tester, String label) =>
        tester.tap(find.text(label));

    Future<void> after(WidgetTester tester, int ms) =>
        tester.pump(Duration(milliseconds: ms));

    List<double> prints(StatsComputed d) => [
      for (final b in d.byWeekday) b.prints.toDouble(),
    ];
    List<double> grams(StatsComputed d) => [
      for (final b in d.byWeekday) b.grams,
    ];
    double axisOf(List<double> v) =>
        v.fold<double>(1, (a, b) => a > b ? a : b) * 1.2;

    testWidgets('draw themselves from the left, one bar after another, on '
        'their first showing', (tester) async {
      final data = fixture();
      await tester.pumpWidget(card(data));
      await tester.pump();
      expect(heights(tester), everyElement(0));
      expect(
        top(tester),
        axisOf(grams(data)),
        reason: 'the axis is not part of it',
      );

      await after(tester, 300);
      final mid = heights(tester);
      expect(mid.first, greaterThan(0));
      expect(mid.last, 0, reason: 'the last bar has not started');

      await tester.pumpAndSettle();
      expect(heights(tester), grams(data));
    });

    testWidgets('are not also slid by fl_chart', (tester) async {
      await tester.pumpWidget(card(fixture()));

      expect(
        tester.widget<BarChart>(find.byType(BarChart)).duration,
        Duration.zero,
      );
      await tester.pumpAndSettle();
    });

    testWidgets('are there at once where animations are off', (tester) async {
      final data = fixture();
      await tester.pumpWidget(card(data, reduced: true));
      await tester.pump();

      expect(heights(tester), grams(data));
      await tester.pumpAndSettle();
    });

    testWidgets('are not drawn again when the card is built again', (
      tester,
    ) async {
      final motion = StatsMotion();
      final data = fixture();
      await tester.pumpWidget(card(data, motion: motion));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());

      await tester.pumpWidget(card(data, motion: motion));
      await tester.pump();

      expect(heights(tester), grams(data));
    });

    testWidgets('another metric: the old bars fall, then the new ones grow '
        'on the new axis', (tester) async {
      final data = fixture();
      await tester.pumpWidget(card(data));
      await tester.pumpAndSettle();
      final before = heights(tester);

      await tapMetric(tester, pl.statsMetricPrints);
      await tester.pump();
      await after(tester, 100);
      final falling = heights(tester);
      for (var i = 0; i < before.length; i++) {
        expect(falling[i], lessThan(before[i]), reason: 'bar $i');
        expect(
          falling[i],
          greaterThan(0),
          reason: 'bar $i not yet on the floor',
        );
      }
      expect(top(tester), axisOf(grams(data)), reason: 'still the old axis');

      await after(tester, 150);
      expect(
        top(tester),
        axisOf(prints(data)),
        reason: 'the axis moved while empty',
      );
      expect(heights(tester), everyElement(0));
      await after(tester, 100);
      final growing = heights(tester);
      expect(growing.first, greaterThan(0));
      expect(growing.last, 0);

      await tester.pumpAndSettle();
      expect(heights(tester), prints(data));
    });

    testWidgets('a second change while the bars fall goes on from where they '
        'are', (tester) async {
      final data = fixture();
      await tester.pumpWidget(card(data));
      await tester.pumpAndSettle();

      await tapMetric(tester, pl.statsMetricPrints);
      await tester.pump();
      await after(tester, 100);
      final seen = heights(tester);

      await tapMetric(tester, pl.statsMetricTime);
      await tester.pump();

      expect(heights(tester), seen);
      expect(top(tester), axisOf(grams(data)));

      await after(tester, 100);
      final lower = heights(tester);
      for (var i = 0; i < seen.length; i++) {
        expect(lower[i], lessThan(seen[i]), reason: 'bar $i keeps falling');
        expect(lower[i], greaterThan(0), reason: 'bar $i is not down yet');
      }
      expect(top(tester), axisOf(grams(data)), reason: 'still the old axis');

      await tester.pumpAndSettle();
      expect(heights(tester), [
        for (final b in data.byWeekday) b.seconds.toDouble(),
      ]);
    });

    testWidgets('a change while the new bars grow lets what is drawn fall, '
        'with no jump', (tester) async {
      final data = fixture();
      await tester.pumpWidget(card(data));
      await tester.pumpAndSettle();

      await tapMetric(tester, pl.statsMetricPrints);
      await tester.pump();
      await after(tester, 250);
      await after(tester, 500);
      final seen = heights(tester);
      expect(seen.first, greaterThan(0));
      expect(seen.last, lessThan(prints(data).last));

      await tapMetric(tester, pl.statsMetricTime);
      await tester.pump();

      expect(heights(tester), seen);
      expect(top(tester), axisOf(prints(data)));

      await after(tester, 100);
      final falling = heights(tester);
      for (var i = 0; i < seen.length; i++) {
        if (seen[i] == 0) continue;
        expect(falling[i], lessThan(seen[i]), reason: 'bar $i falls');
        expect(falling[i], greaterThan(0), reason: 'bar $i is not down yet');
      }
      expect(top(tester), axisOf(prints(data)), reason: 'still the old axis');

      await tester.pumpAndSettle();
      expect(heights(tester), [
        for (final b in data.byWeekday) b.seconds.toDouble(),
      ]);
    });

    testWidgets('another metric is a plain change where animations are off', (
      tester,
    ) async {
      final data = fixture();
      await tester.pumpWidget(card(data, reduced: true));
      await tester.pumpAndSettle();

      await tapMetric(tester, pl.statsMetricPrints);
      await tester.pump();

      expect(heights(tester), prints(data));
      expect(top(tester), axisOf(prints(data)));
      await tester.pumpAndSettle();
    });

    testWidgets('a new range with other figures: the bars fall and grow', (
      tester,
    ) async {
      final first = fixture();
      final other = fixture(heavy: true);
      expect(grams(other), isNot(grams(first)));
      await tester.pumpWidget(card(first));
      await tester.pumpAndSettle();
      final before = heights(tester);

      await tester.pumpWidget(card(other));
      await tester.pump();
      await after(tester, 100);
      for (var i = 0; i < before.length; i++) {
        expect(heights(tester)[i], lessThan(before[i]), reason: 'bar $i');
        expect(heights(tester)[i], greaterThan(0), reason: 'bar $i is up');
      }

      await tester.pumpAndSettle();
      expect(heights(tester), grams(other));
    });

    testWidgets('the same figures again leave the bars alone', (tester) async {
      await tester.pumpWidget(card(fixture()));
      await tester.pumpAndSettle();
      final before = heights(tester);

      await tester.pumpWidget(card(fixture()));
      await tester.pump();

      await after(tester, 100);
      expect(heights(tester), before);
    });

    testWidgets('leaving mid-fall is clean', (tester) async {
      await tester.pumpWidget(card(fixture()));
      await tester.pumpAndSettle();
      await tapMetric(tester, pl.statsMetricPrints);
      await tester.pump();
      await after(tester, 100);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });

    testWidgets('the system turning animations off mid-fall puts the new '
        'bars up at once', (tester) async {
      final data = fixture();
      await tester.pumpWidget(card(data));
      await tester.pumpAndSettle();
      await tapMetric(tester, pl.statsMetricPrints);
      await tester.pump();
      await after(tester, 100);

      await tester.pumpWidget(card(data, reduced: true));
      await tester.pump();

      expect(heights(tester), prints(data));
      expect(top(tester), axisOf(prints(data)));
      await tester.pumpAndSettle();
      expect(heights(tester), prints(data));
    });

    testWidgets('on the screen, the first showing is drawn too', (
      tester,
    ) async {
      await open(tester, settle: false);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      List<List<double>> all() => [
        for (final c in tester.widgetList<BarChart>(find.byType(BarChart)))
          [for (final g in c.data.barGroups) g.barRods.single.toY],
      ];
      final mid = all();
      expect(mid, hasLength(3));
      expect(mid[1].first, greaterThan(0));
      expect(mid[1].last, 0, reason: 'the wave has not reached the last bar');

      await tester.pumpAndSettle();
      final done = all();
      for (var i = 0; i < 3; i++) {
        expect(mid[i].any((h) => h > 0), isTrue, reason: 'chart $i has begun');
        expect(done[i].any((h) => h > 0), isTrue, reason: 'chart $i has data');
        expect(mid[i], isNot(done[i]), reason: 'chart $i was still drawing');
      }
    });
  });
}
