import 'dart:math' as math;

import 'package:app_util/app_util.dart';
import 'package:clock/clock.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/datetime_format.dart';
import '../../../core/theme/dash_theme.dart';
import '../../../l10n/app_localizations.dart';

/// Pieces shared by the two sensor-history sheets (AMS units and printer
/// heaters), which differ only in the series they plot.

/// Thins a recorded series down to at most [budget] points, always keeping the
/// newest one (the stat row reads "current" off it).
///
/// Both recorders sample once a minute, so the 7-day window is ~10k points —
/// more than the chart is wide in pixels, and every one of them is a spot
/// fl_chart curves, fills and hit-tests. Decimating by stride rather than
/// averaging keeps real recorded values on screen, and the true extremes are
/// still shown: min/max/avg above the chart come from the server, computed over
/// every sample in the window.
List<T> thinnedForChart<T>(List<T> points, {int budget = 480}) {
  if (points.length <= budget) return points;
  final stride = (points.length / budget).ceil();
  return [
    for (var i = 0; i < points.length; i += stride) points[i],
    if ((points.length - 1) % stride != 0) points.last,
  ];
}

/// Compact segmented time-range picker (its own row so it wraps independently
/// of the metric toggle on narrow screens).
class HistoryRangeSelector extends StatelessWidget {
  const HistoryRangeSelector({
    super.key,
    required this.ranges,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
  });

  final List<int> ranges;
  final int selected;
  final String Function(int hours) labelOf;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<int>(
      showSelectedIcon: false,
      segments: [
        for (final h in ranges)
          ButtonSegment(value: h, label: Text(labelOf(h))),
      ],
      selected: {selected},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

/// One labelled figure in the row above a history chart (current / avg / …).
class HistoryStat extends StatelessWidget {
  const HistoryStat({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: DashSpace.xs),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: DashWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

/// Label of a history window in the range picker. The four values are the ones
/// the sheets offer; anything else reads as the 24 h default.
String sensorRangeLabel(AppLocalizations l10n, int hours) => switch (hours) {
  6 => l10n.sensorHistoryRange6h,
  48 => l10n.sensorHistoryRange48h,
  168 => l10n.sensorHistoryRange7d,
  _ => l10n.sensorHistoryRange24h,
};

/// The window choices both sensor-history sheets offer, in hours.
const historyRanges = [6, 24, 48, 168];

/// X domain of a history chart and the bottom-axis label for it.
typedef HistoryWindow = ({
  double minX,
  double maxX,
  String Function(DateTime) bottomLabel,
});

/// The last [hours] up to now. The window is fixed to the full span so a sparse
/// series still reads correctly.
HistoryWindow historyWindow(BuildContext context, int hours) {
  final maxX = clock.now().millisecondsSinceEpoch.toDouble();
  final fmt = DateTimeFormats.of(context);
  return (
    minX: maxX - hours * 3600 * 1000,
    maxX: maxX,
    bottomLabel: hours > 24 ? fmt.dayMonthNumeric : fmt.time,
  );
}

/// Axis titles of a history chart: the value on the left, time labels across
/// [window] at the bottom, up to four as the text size allows. Both sheets share
/// this exact layout.
///
/// Neither axis labels its upper end, and the bottom one neither end: fl_chart
/// puts those beside the ticks of the interval, where they run into them.
FlTitlesData historyAxes({
  required BuildContext context,
  required TextStyle? axis,
  required HistoryWindow window,
}) {
  // One width for every tick, the widest a time or date gets. Measured one by
  // one, "12:47 PM" and "6:47 AM" disagree on which ticks to name, and name
  // two that touch or none at all.
  final width = [
    for (final hour in const [10, 22])
      textWidth(
        context,
        window.bottomLabel(DateTime(2026, 12, 28, hour, 58)),
        axis ?? const TextStyle(),
      ),
  ].reduce(math.max);
  return FlTitlesData(
    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    leftTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        maxIncluded: false,
        reservedSize: DashSize.d40,
        getTitlesWidget: (v, meta) => Text(v.toInt().toString(), style: axis),
      ),
    ),
    bottomTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        minIncluded: false,
        maxIncluded: false,
        reservedSize: MediaQuery.textScalerOf(context).scale(DashSize.d24),
        interval: (window.maxX - window.minX) / 4,
        getTitlesWidget: (v, meta) {
          // Centred on its tick: nearer an end than half its width, it would be
          // cut at the chart's edge or run into the other axis.
          if (meta.axisPosition < width / 2 ||
              meta.axisPosition > meta.parentAxisSize - width / 2) {
            return const SizedBox.shrink();
          }
          // At a large text size the ticks stand closer than a label is wide.
          final spacing =
              meta.parentAxisSize *
              meta.appliedInterval /
              (meta.max - meta.min);
          final every = ((width + DashSpace.sm) / spacing).ceil();
          // Counted from the first tick that fits, so one is always named.
          final fitting = ((meta.axisPosition - width / 2) / spacing).floor();
          if (fitting % every != 0) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(top: DashSpace.xs),
            child: Text(
              window.bottomLabel(
                DateTime.fromMillisecondsSinceEpoch(v.toInt()),
              ),
              style: axis,
              softWrap: false,
            ),
          );
        },
      ),
    ),
  );
}

/// One plotted series, in the app's line-chart style.
///
/// The three charts that draw a value over time — AMS humidity, heater
/// temperature, the statistics screen's trend — had this written out
/// identically, down to the 0.15 fill alpha. `preventCurveOverShooting` is the
/// one that matters and the one easiest to forget: without it a curved series
/// dips below its own minimum between two close points, which on a humidity or
/// temperature chart draws a reading that was never recorded.
LineChartBarData dashLineSeries(List<FlSpot> spots, Color color) =>
    LineChartBarData(
      spots: spots,
      isCurved: true,
      preventCurveOverShooting: true,
      color: color,
      barWidth: 2,
      dotData: const FlDotData(show: false),
      belowBarData: BarAreaData(
        show: true,
        color: color.withValues(alpha: DashAlpha.wash),
      ),
    );
