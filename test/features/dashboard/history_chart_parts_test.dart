import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/features/dashboard/widgets/history_chart_parts.dart';
import 'package:clock/clock.dart' as pinned;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

void main() {
  group('thinnedForChart', () {
    test('a short series comes back untouched (the same list)', () {
      final points = [1, 2, 3];

      expect(thinnedForChart(points, budget: 3), same(points));
    });

    test('a long series comes down to budget and keeps both ends', () {
      final thinned = thinnedForChart([
        for (var i = 0; i < 1000; i++) i,
      ], budget: 100);

      expect(thinned.length, lessThanOrEqualTo(101));
      expect(thinned.first, 0);
      expect(thinned.last, 999);
    });

    test('the last point stays, even when the step skips over it', () {
      // 11 points, budget 5 → step 3: 0, 3, 6, 9 and the end pinned on.
      expect(thinnedForChart([for (var i = 0; i < 11; i++) i], budget: 5), [
        0,
        3,
        6,
        9,
        10,
      ]);
    });

    test('a step that lands on the end does not duplicate the last point', () {
      // 10 points, budget 4 → step 3: the last index (9) falls right on the step.
      expect(thinnedForChart([for (var i = 0; i < 10; i++) i], budget: 4), [
        0,
        3,
        6,
        9,
      ]);
    });
  });

  // The sheets' chart as wide as a phone gives it (360 dp and 320 dp less the
  // sheet's padding). The window ends at every 17th minute of a day, since where
  // the ticks fall, and how wide their labels are, follows the hour: "6:47 AM"
  // is narrower than "12:47 PM".
  group('historyAxes', () {
    String clock(DateTime d, int hours) => hours > 24
        ? '${d.day}/${d.month}'
        : '${d.hour % 12 == 0 ? 12 : d.hour % 12}:'
              '${d.minute.toString().padLeft(2, '0')} '
              '${d.hour < 12 ? 'AM' : 'PM'}';

    Widget chart(HistoryWindow window, double width) => Scaffold(
      body: Center(
        child: SizedBox(
          width: width,
          height: DashSize.d240,
          child: Builder(
            builder: (context) => LineChart(
              LineChartData(
                minX: window.minX,
                maxX: window.maxX,
                minY: 0,
                maxY: 44,
                titlesData: historyAxes(
                  context: context,
                  axis: const TextStyle(fontSize: 11),
                  window: window,
                ),
                lineBarsData: [
                  dashLineSeries([
                    FlSpot(window.minX, 28),
                    FlSpot(window.maxX, 38),
                  ], Colors.green),
                ],
              ),
              duration: Duration.zero,
            ),
          ),
        ),
      ),
    );

    for (final width in [328.0, 288.0]) {
      for (final scale in [1.0, 1.5, 2.0]) {
        testWidgets('always names a tick, never one over another or off the '
            'chart: $width dp at text $scale', (tester) async {
          useLogicalWindow(tester, const Size(360, 800));
          final bad = <String>[];
          for (final hours in historyRanges) {
            for (var minute = 0; minute < 24 * 60; minute += 17) {
              final end = DateTime(2026, 11, 30, 0, minute);
              final maxX = end.millisecondsSinceEpoch.toDouble();
              await tester.pumpWidget(
                plApp(
                  chart((
                    minX: maxX - hours * 3600 * 1000,
                    maxX: maxX,
                    bottomLabel: (d) => clock(d, hours),
                  ), width),
                  builder: textScaled(scale),
                ),
              );
              await tester.pump();

              List<Rect> labels(bool Function(String) which) => [
                for (final element
                    in find
                        .descendant(
                          of: find.byType(LineChart),
                          matching: find.byType(Text),
                        )
                        .evaluate())
                  if (which((element.widget as Text).data!))
                    tester.getRect(find.byWidget(element.widget)),
              ];
              final box = tester.getRect(find.byType(LineChart));
              final times = labels((s) => s.contains(RegExp('[:/]')))
                ..sort((a, b) => a.left.compareTo(b.left));
              final at = '$hours h ending ${end.hour}:${end.minute}';
              if (times.isEmpty) bad.add('$at: no time label');
              for (final (i, rect) in times.indexed) {
                if (rect.left < box.left || rect.right > box.right) {
                  bad.add('$at: off the chart');
                }
                if (i > 0 && rect.left <= times[i - 1].right) {
                  bad.add('$at: two labels touch');
                }
              }
              final values = labels((s) => !s.contains(RegExp('[:/]')))
                ..sort((a, b) => a.top.compareTo(b.top));
              for (var i = 1; i < values.length; i++) {
                if (values[i].top < values[i - 1].bottom) {
                  bad.add('$at: two values overlap');
                }
              }
            }
          }
          expect(tester.takeException(), isNull);
          expect(bad.take(5), isEmpty, reason: '${bad.length} in all');
        });
      }
    }
  });

  testWidgets('historyWindow ends at the clock and spans the hours asked', (
    tester,
  ) async {
    final end = DateTime.utc(2031, 3, 9, 12);
    late HistoryWindow window;
    await pinned.withClock(pinned.Clock.fixed(end), () async {
      await tester.pumpWidget(
        plApp(
          Builder(
            builder: (context) {
              window = historyWindow(context, 6);
              return const SizedBox();
            },
          ),
        ),
      );
    });

    expect(window.maxX, end.millisecondsSinceEpoch.toDouble());
    expect(window.minX, end.millisecondsSinceEpoch - 6 * 3600 * 1000);
  });
}
