import 'dart:math' as math;

import 'package:app_util/app_util.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:app_diagnostics/app_diagnostics.dart';
import '../../core/format/datetime_format.dart';
import '../../core/format/duration_format.dart';
import '../../core/models/archive_stats.dart';
import '../../core/models/inventory.dart' show StockStats;
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../common/dash_async.dart';
import '../common/print_run_labels.dart';
import '../common/section_card.dart';
import 'stats_common.dart';
import 'stats_computed.dart';
import 'stats_heat_grid.dart';
import 'stats_motion.dart';
import 'stats_providers.dart';
import '../dashboard/widgets/history_chart_parts.dart';

// ── Failure Analysis ────────────────────────────────────────────────────────

class FailureAnalysisCard extends ConsumerWidget {
  const FailureAnalysisCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final rangeLabel = statsRangeLabel(
      l10n,
      ref.watch(statsFilterProvider).range,
    );
    final async = ref.watch(failureAnalysisProvider);
    return SectionCard(
      icon: Icons.error_outline,
      iconAction: true,
      title: l10n.statsFailureAnalysis,
      // The causes this card groups by are set per run in the print log, and
      // that is the only place they can be set — so the widget that shows a
      // pile of "Unknown" is also the way to go and name them.
      action: logTag(
        'stats.open_print_log',
        IconButton(
          icon: const Icon(Icons.receipt_long_outlined, size: DashIcon.md),
          tooltip: l10n.printLogTitle,
          onPressed: () => context.push('/print-log'),
        ),
      ),
      child: dashAsyncStrip(
        context,
        async,
        height: DashSize.d80,
        failureMessage: l10n.statsLoadFailed,
        data: (f) {
          // Inks: this paints the rate itself, in monoDisplay.
          final rateColor = f.failureRate <= 5
              ? t.accentGreenInk
              : (f.failureRate <= 15 ? t.accentOrangeInk : t.dangerInk);
          final reasons = f.failuresByReason.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${fmtNum(f.failureRate)}%',
                    style: t.monoDisplay.copyWith(color: rateColor),
                  ),
                  const SizedBox(width: DashSpace.md),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: DashSpace.xs),
                      child: Text(rangeLabel, style: t.labelSoft),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: DashSpace.xs),
              Text(
                l10n.statsFailedOfTotal(f.failedPrints, f.totalPrints),
                style: t.label,
              ),
              if (reasons.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: DashSpace.md),
                  child: Text(
                    l10n.statsNoFailures,
                    style: TextStyle(
                      fontFamily: DashTokens.fontUi,
                      color: t.textSecondary,
                    ),
                  ),
                )
              else ...[
                const SizedBox(height: DashSpace.lg),
                Text(
                  l10n.statsTopFailureReasons,
                  style: t.micro.copyWith(color: t.accentGreenInk),
                ),
                const SizedBox(height: DashSpace.sm),
                for (final e in reasons.take(5))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: DashSpace.xs),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            // The server groups by its own i18n key, so the
                            // raw map key reads `filamentRunout` on screen.
                            failureReasonLabel(l10n, e.key),
                            overflow: TextOverflow.ellipsis,
                            style: t.bodySoft,
                          ),
                        ),
                        Text('${e.value}', style: t.monoValue),
                      ],
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

// ── Print Activity (heatmap) ───────────────────────────────────────────────

class PrintActivityCard extends StatelessWidget {
  const PrintActivityCard({super.key, required this.data, required this.fmt});

  final StatsComputed data;
  final DateTimeFormats fmt;

  static const _margin = 3.0;
  // Half the gap on each side of a cell; the legend swatches use it too.
  static const _cellInset = _margin / 2;
  static const _labelW = 30.0;

  /// Widest window shown (GitHub-style ~1 year). "All time" on a
  /// multi-year history would otherwise paint `weeks*7` cells and a grid that
  /// scrolls sideways without end — cap to the most recent window instead of
  /// growing unbounded.
  static const _maxWeeks = 53;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final days = data.printsByDay;
    final maxCount = days.values.fold<int>(1, math.max);

    // Range: from Monday of the week with earliest print to today, capped to
    // the most recent [_maxWeeks].
    final sorted = days.keys.toList()..sort();
    final first = sorted.first;
    final last = sorted.last;
    final fullStartMonday = first.subtract(Duration(days: first.weekday - 1));
    final fullWeeks = (last.difference(fullStartMonday).inDays ~/ 7) + 1;
    final weeks = fullWeeks > _maxWeeks ? _maxWeeks : fullWeeks;
    final startMonday = fullWeeks > _maxWeeks
        ? fullStartMonday.add(Duration(days: (fullWeeks - _maxWeeks) * 7))
        : fullStartMonday;

    final track = t.gaugeTrack;
    final labelStyle = t.microSoft;

    Color cellColor(DateTime day) {
      final n = days[day] ?? 0;
      if (n == 0) return track;
      return Color.lerp(track, t.accentGreen, (n / maxCount).clamp(0.2, 1.0))!;
    }

    DateTime dayAt(int w, int d) => startMonday.add(Duration(days: w * 7 + d));

    final wd = fmt.shortWeekdaysMondayFirst;
    String weekdayLabel(int d) => d.isEven ? wd[d] : '';

    return SectionCard(
      icon: Icons.calendar_month_outlined,
      title: l10n.statsPrintActivity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, c) {
              // Cell scaled so grid (+ label column) fills card width.
              // For very long ranges, scale down to minimum and enable horizontal scroll.
              final avail = c.maxWidth - _labelW;
              var size = avail / weeks - _margin;
              final scroll = size < 9;
              if (scroll) size = 14;
              final colW = size + _margin;

              // Month header: label above column when month starts.
              final monthRow = Row(
                children: [
                  const SizedBox(width: _labelW),
                  for (var w = 0; w < weeks; w++)
                    SizedBox(
                      width: colW,
                      child:
                          (w == 0 || dayAt(w, 0).month != dayAt(w - 1, 0).month)
                          ? Text(
                              fmt.monthAbbr(dayAt(w, 0)),
                              style: labelStyle,
                              overflow: TextOverflow.visible,
                            )
                          : null,
                    ),
                ],
              );

              final body = Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Weekday label column.
                  Column(
                    children: [
                      for (var d = 0; d < 7; d++)
                        SizedBox(
                          width: _labelW,
                          height: colW,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(weekdayLabel(d), style: labelStyle),
                          ),
                        ),
                    ],
                  ),
                  HeatGrid(
                    id: 'activity',
                    weeks: weeks,
                    cell: size,
                    pitch: colW,
                    colors: [
                      for (var w = 0; w < weeks; w++)
                        for (var d = 0; d < 7; d++) cellColor(dayAt(w, d)),
                    ],
                  ),
                ],
              );

              final content = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  monthRow,
                  const SizedBox(height: DashSpace.xs),
                  body,
                ],
              );
              return scroll
                  ? SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      child: content,
                    )
                  : content;
            },
          ),
          const SizedBox(height: DashSpace.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(l10n.statsHeatmapLess, style: labelStyle),
              const SizedBox(width: DashSpace.sm),
              for (final frac in [0.0, 0.33, 0.66, 1.0])
                Container(
                  width: DashSize.d12,
                  height: DashSize.d12,
                  margin: const EdgeInsets.all(_cellInset),
                  decoration: BoxDecoration(
                    color: frac == 0
                        ? track
                        : Color.lerp(track, t.accentGreen, frac)!,
                    borderRadius: BorderRadius.circular(DashRadius.xs),
                  ),
                ),
              const SizedBox(width: DashSpace.sm),
              Text(l10n.statsHeatmapMore, style: labelStyle),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Records ─────────────────────────────────────────────────────────────────

class RecordsCard extends StatelessWidget {
  const RecordsCard({super.key, required this.data, required this.fmt});

  final StatsComputed data;
  final DateTimeFormats fmt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rows = <Widget>[];

    void add(IconData icon, String label, String value, String? sub) {
      rows.add(_RecordRow(icon: icon, label: label, value: value, sub: sub));
    }

    final longest = data.longest;
    if (longest?.effectiveSeconds != null) {
      add(
        Icons.schedule,
        l10n.statsLongestPrint,
        formatSeconds(l10n, longest!.effectiveSeconds!),
        longest.printName,
      );
    }
    final heaviest = data.heaviest;
    if (heaviest?.filamentUsedGrams != null) {
      add(
        Icons.inventory_2_outlined,
        l10n.statsHeaviestPrint,
        fmtGrams(heaviest!.filamentUsedGrams!),
        heaviest.printName,
      );
    }
    final exp = data.mostExpensive;
    if (exp != null) {
      add(
        Icons.payments_outlined,
        l10n.statsMostExpensive,
        fmtNum(runCost(exp)),
        exp.printName,
      );
    }
    // Server ≥ 1.2.5.2 only — stays absent rather than reading 0 kWh elsewhere.
    final hungriest = data.hungriest;
    if (hungriest?.energyKwh != null) {
      add(
        Icons.bolt_outlined,
        l10n.statsMostEnergy,
        l10n.statsKwh(hungriest!.energyKwh!.toStringAsFixed(2)),
        hungriest.printName,
      );
    }
    if (data.busiestDay != null) {
      add(
        Icons.calendar_today,
        l10n.statsBusiestDay,
        l10n.statsPrintsCount(data.busiestDayCount),
        fmt.dateNamedMonth(data.busiestDay!),
      );
    }
    if (data.bestSuccessStreak > 0) {
      add(
        Icons.bolt,
        l10n.statsSuccessStreak,
        l10n.statsConsecutive(data.bestSuccessStreak),
        null,
      );
    }

    return SectionCard(
      icon: Icons.emoji_events_outlined,
      title: l10n.statsRecords,
      child: Column(children: rows),
    );
  }
}

class _RecordRow extends StatelessWidget {
  const _RecordRow({
    required this.icon,
    required this.label,
    required this.value,
    this.sub,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: DashIcon.lg, color: t.accentGreenInk),
          const SizedBox(width: DashSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: t.label.copyWith(color: t.textSecondary)),
                if (sub != null)
                  Text(
                    sub!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.microSoft,
                  ),
              ],
            ),
          ),
          const SizedBox(width: DashSpace.sm),
          Text(value, style: t.monoTitle),
        ],
      ),
    );
  }
}

// ── Bar list (shared for breakdowns) ─────────────────────────────────────

class BarList extends StatefulWidget {
  const BarList({super.key, required this.motionId, required this.rows});

  /// Names this list for [StatsMotion]: the first time it is built, its rows
  /// rise one after another and each bar grows once its row is there.
  final String motionId;

  /// (label, value-text, fraction 0..1, optional color).
  final List<({String label, String value, double fraction, Color? color})>
  rows;

  @override
  State<BarList> createState() => _BarListState();
}

class _BarListState extends State<BarList> {
  /// True for the rows built in the first frame only: a row that arrives later
  /// (another range has one more printer) is simply there.
  late bool _first;

  /// How far into its rise a row's bar starts to grow.
  static final _growAfter = DashMotion.enter ~/ 2;
  static const _staggered = 5;

  @override
  void initState() {
    super.initState();
    _first = StatsMotion.of(context).claim(widget.motionId);
    if (_first) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _first = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final rows = widget.rows;
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          // Keyed by place: a row that changes metric keeps its widgets, so its
          // bar moves from where it is instead of being drawn again.
          DashRiseIn(
            key: ValueKey('stats_bar_${widget.motionId}_$i'),
            play: _first,
            delay: DashMotion.stagger * math.min(i, _staggered),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        rows[i].label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.body,
                      ),
                    ),
                    const SizedBox(width: DashSpace.sm),
                    DashRollingText(rows[i].value, style: t.monoLabel),
                  ],
                ),
                const SizedBox(height: DashSpace.xs),
                GrowingBar(
                  value: rows[i].fraction.clamp(0, 1).toDouble(),
                  height: DashSize.d8,
                  color: rows[i].color,
                  grow: _first,
                  delay:
                      DashMotion.stagger * math.min(i, _staggered) + _growAfter,
                ),
              ],
            ),
          ),
          if (i != rows.length - 1) const SizedBox(height: DashSpace.md),
        ],
      ],
    );
  }
}

// ── By supplier / by material number ───────────────────────────────────────

/// Consumption per purchase-source supplier, heaviest first as the server
/// sorts it, with stock and spend under each bar.
class SupplierStatsCard extends ConsumerWidget {
  const SupplierStatsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return _StockStatsCard(
      icon: Icons.local_shipping_outlined,
      title: l10n.statsBySupplier,
      hint: l10n.statsBySupplierHint,
      failed: l10n.statsBySupplierFailed,
      stats: ref.watch(supplierStatsProvider),
    );
  }
}

/// The same per spool material number (#2870).
class MaterialNumberStatsCard extends ConsumerWidget {
  const MaterialNumberStatsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return _StockStatsCard(
      icon: Icons.numbers,
      title: l10n.statsByMaterialNumber,
      hint: l10n.statsByMaterialNumberHint,
      failed: l10n.statsByMaterialNumberFailed,
      stats: ref.watch(materialNumberStatsProvider),
    );
  }
}

/// Absent while it loads and when nothing is grouped: most inventories never
/// name a supplier or number a spool, and a card saying so on every visit is
/// noise. A failed read is shown, because it is not the same answer as "none".
class _StockStatsCard extends StatelessWidget {
  const _StockStatsCard({
    required this.icon,
    required this.title,
    required this.hint,
    required this.failed,
    required this.stats,
  });

  final IconData icon;
  final String title;
  final String hint;
  final String failed;
  final AsyncValue<List<StockStats>> stats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final rows = stats.value ?? const <StockStats>[];
    if (!stats.hasError && rows.isEmpty) return const SizedBox.shrink();
    final heaviest = rows.fold<double>(
      1,
      (m, r) => math.max(m, r.consumedGrams),
    );

    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.md),
      child: SectionCard(
        icon: icon,
        title: title,
        child: stats.hasError
            ? Text(failed, style: t.bodyPlain.copyWith(color: t.textSecondary))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(hint, style: t.label.copyWith(color: t.textSecondary)),
                  const SizedBox(height: DashSpace.md),
                  for (final (i, row) in rows.indexed) ...[
                    if (i > 0) const SizedBox(height: DashSpace.md),
                    BarList(
                      // Keyed: a supplier that drops out of the list must not
                      // hand its state to the one that moves up.
                      key: ValueKey(row.label),
                      motionId: 'stock.$title.${row.label}',
                      rows: [
                        (
                          label: row.label,
                          value: fmtGrams(row.consumedGrams),
                          fraction: row.consumedGrams / heaviest,
                          color: null,
                        ),
                      ],
                    ),
                    const SizedBox(height: DashSpace.xs),
                    Text(
                      l10n.statsSupplierDetail(
                        l10n.inventorySpoolCount(row.spoolCount),
                        fmtGrams(row.remainingGrams),
                        fmtNum(row.cost),
                      ),
                      style: t.label.copyWith(color: t.textSecondary),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

// ── Printer Stats (metric toggle) ──────────────────────────────────────────

class PrinterStatsCard extends ConsumerStatefulWidget {
  const PrinterStatsCard({super.key, required this.data});

  final StatsComputed data;

  @override
  ConsumerState<PrinterStatsCard> createState() => _PrinterStatsCardState();
}

class _PrinterStatsCardState extends ConsumerState<PrinterStatsCard> {
  StatMetric _metric = StatMetric.weight;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final names = ref.watch(printerLabelsProvider);
    final entries = widget.data.byPrinter.entries.toList()
      ..sort((a, b) => _metric.of(b.value).compareTo(_metric.of(a.value)));
    final maxVal = entries.fold<num>(
      1,
      (m, e) => math.max(m, _metric.of(e.value)),
    );

    return SectionCard(
      icon: Icons.print_outlined,
      title: l10n.statsByPrinter,
      stackAction: true,
      action: MetricToggle(
        value: _metric,
        onChanged: (m) => setState(() => _metric = m),
      ),
      child: BarList(
        motionId: 'by_printer',
        rows: [
          for (final e in entries)
            (
              label: names[e.key] ?? l10n.statsPrinterFallback('${e.key}'),
              value: _metric.format(l10n, _metric.of(e.value)),
              fraction: _metric.of(e.value) / maxVal,
              color: null,
            ),
        ],
      ),
    );
  }
}

// ── Filament Trends — header ──────────────────────────────────────────────

class FilamentTrendsHeader extends StatelessWidget {
  const FilamentTrendsHeader({super.key, required this.stats});

  final ArchiveStats stats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final avg = stats.totalPrints == 0
        ? 0.0
        : stats.totalFilamentGrams / stats.totalPrints;
    return SectionCard(
      icon: Icons.trending_up,
      title: l10n.statsFilamentTrends,
      child: Row(
        children: [
          Expanded(
            child: _Metric(
              label: l10n.statsPeriodFilament,
              value: fmtGrams(stats.totalFilamentGrams),
            ),
          ),
          Expanded(
            child: _Metric(
              label: l10n.statsPeriodCost,
              value: fmtNum(stats.totalCost),
            ),
          ),
          Expanded(
            child: _Metric(label: l10n.statsAvgPerPrint, value: fmtGrams(avg)),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: t.micro),
        Text(value, style: t.monoTitle),
      ],
    );
  }
}

// ── Usage / energy over time (line charts) ──────────────────────────────

class UsageOverTimeCard extends StatelessWidget {
  const UsageOverTimeCard({super.key, required this.data, required this.fmt});

  final StatsComputed data;
  final DateTimeFormats fmt;

  @override
  Widget build(BuildContext context) => _OverTimeChart(
    icon: Icons.show_chart,
    title: AppLocalizations.of(context).statsUsageOverTime,
    points: data.usageOverTime,
    fmt: fmt,
    color: DashTokens.of(context).accentGreen,
    formatY: (v) =>
        v >= 1000 ? '${(v / 1000).toStringAsFixed(1)}k' : v.toInt().toString(),
  );
}

/// Energy drawn per day. Only reachable when [StatsComputed.hasEnergyData] —
/// the readings come per-print from `/archives/slim` on servers from 1.2.5.2,
/// and an older one (or an install that never had energy tracking on) would
/// otherwise get a flat zero line reading as "you used no power".
class EnergyOverTimeCard extends StatelessWidget {
  const EnergyOverTimeCard({super.key, required this.data, required this.fmt});

  final StatsComputed data;
  final DateTimeFormats fmt;

  @override
  Widget build(BuildContext context) => _OverTimeChart(
    icon: Icons.electric_bolt,
    title: AppLocalizations.of(context).statsEnergyOverTime,
    points: data.energyOverTime,
    fmt: fmt,
    color: DashTokens.of(context).accentBlue,
    // kWh per day lands in single digits, where the filament chart's
    // integer axis would collapse every day into "0" or "1".
    formatY: (v) => v.toStringAsFixed(v >= 10 ? 0 : 1),
  );
}

class _OverTimeChart extends StatelessWidget {
  const _OverTimeChart({
    required this.icon,
    required this.title,
    required this.points,
    required this.fmt,
    required this.color,
    required this.formatY,
  });

  final IconData icon;
  final String title;
  final List<MapEntry<DateTime, double>> points;
  final DateTimeFormats fmt;
  final Color color;
  final String Function(double) formatY;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final axisStyle = t.monoMicro;
    if (points.length < 2) {
      return SectionCard(
        icon: icon,
        title: title,
        child: SizedBox(
          height: DashSize.d64,
          child: Center(
            child: Text(
              l10n.statsEmpty,
              style: TextStyle(
                fontFamily: DashTokens.fontUi,
                color: t.textSecondary,
              ),
            ),
          ),
        ),
      );
    }
    final spots = [
      for (var i = 0; i < points.length; i++)
        FlSpot(i.toDouble(), points[i].value),
    ];
    final maxY = points.fold<double>(1, (m, e) => math.max(m, e.value));

    return SectionCard(
      icon: icon,
      title: title,
      child: SizedBox(
        height: DashSize.d192,
        child: StatsRevealIn(
          id: 'over_time.$title',
          reveal: StatsReveal.fromLeft,
          child: LineChart(
            LineChartData(
              minY: 0,
              maxY: maxY * 1.15,
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: DashSize.d40,
                    getTitlesWidget: (v, meta) =>
                        Text(formatY(v), style: axisStyle),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: DashSize.d24,
                    interval: (points.length / 4).ceilToDouble(),
                    getTitlesWidget: (v, meta) {
                      final i = v.round();
                      if (i < 0 || i >= points.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: DashSpace.xs),
                        child: Text(
                          fmt.dayNamedMonth(points[i].key),
                          style: axisStyle,
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineBarsData: [dashLineSeries(spots, color)],
            ),
            duration: DashMotion.of(context, DashMotion.value),
            curve: DashMotion.curve,
          ),
        ),
      ),
    );
  }
}

// ── By Material (donut + metric toggle) ────────────────────────────────────────────

class ByMaterialCard extends StatefulWidget {
  const ByMaterialCard({super.key, required this.data});

  final StatsComputed data;

  @override
  State<ByMaterialCard> createState() => _ByMaterialCardState();
}

class _ByMaterialCardState extends State<ByMaterialCard> {
  StatMetric _metric = StatMetric.weight;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final entries = widget.data.byMaterial.entries.toList()
      ..sort((a, b) => _metric.of(b.value).compareTo(_metric.of(a.value)));
    final total = entries.fold<num>(0, (s, e) => s + _metric.of(e.value));

    // Two ways a slice stops being worth its own colour, both pooled into one
    // neutral arc at the end of the ring:
    //
    //  - under [pooledShare] it renders as a two-pixel splinter, which reads as
    //    a rendering glitch rather than as data;
    //  - past the palette it would *reuse* a colour already on the ring, so two
    //    legend rows would carry the same dot and neither would identify its
    //    own arc (the old `i % seriesPalette.length`).
    //
    // The legend keeps every row and every number — nothing is hidden, the tail
    // just stops pretending to be individually findable on a 120px ring.
    const pooledShare = 0.02;
    bool pooled(int i) =>
        i >= seriesPalette.length ||
        (total > 0 && _metric.of(entries[i].value) / total < pooledShare);
    Color colorFor(int i) => pooled(i) ? t.textTertiary : seriesPalette[i];

    final pooledTotal = [
      for (var i = 0; i < entries.length; i++)
        if (pooled(i)) _metric.of(entries[i].value),
    ].fold<num>(0, (s, v) => s + v);

    // Beside the legend while it has room; above it at a large text size, where
    // a ring and a column of figures side by side leave the names a sliver.
    final chart = SizedBox(
      width: DashSize.d128,
      height: DashSize.d128,
      child: StatsRevealIn(
        id: 'by_material',
        reveal: StatsReveal.clockwise,
        child: PieChart(
          PieChartData(
            sectionsSpace: 2,
            centerSpaceRadius: DashSize.d32,
            sections: [
              for (var i = 0; i < entries.length; i++)
                if (!pooled(i))
                  PieChartSectionData(
                    value: _metric.of(entries[i].value).toDouble(),
                    color: colorFor(i),
                    radius: DashSize.d20,
                    showTitle: false,
                  ),
              if (pooledTotal > 0)
                PieChartSectionData(
                  value: pooledTotal.toDouble(),
                  color: t.textTertiary,
                  radius: DashSize.d20,
                  showTitle: false,
                ),
            ],
          ),
          duration: DashMotion.of(context, DashMotion.value),
          curve: DashMotion.curve,
        ),
      ),
    );
    final legend = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < entries.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: DashSpace.xs),
            child: Row(
              children: [
                Expanded(
                  child: LegendDot(color: colorFor(i), text: entries[i].key),
                ),
                DashRollingText(
                  '${_metric.format(l10n, _metric.of(entries[i].value))} · ${total == 0 ? 0 : (_metric.of(entries[i].value) / total * 100).round()}%',
                  style: t.monoLabel,
                ),
              ],
            ),
          ),
      ],
    );

    return SectionCard(
      icon: Icons.category_outlined,
      title: l10n.statsByMaterialTitle,
      stackAction: true,
      action: MetricToggle(
        value: _metric,
        onChanged: (m) => setState(() => _metric = m),
      ),
      child: dashLargeText(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: chart),
                const SizedBox(height: DashSpace.lg),
                legend,
              ],
            )
          : Row(
              children: [
                chart,
                const SizedBox(width: DashSpace.lg),
                Expanded(child: legend),
              ],
            ),
    );
  }
}

// ── Success by Material ─────────────────────────────────────────────────────

class SuccessByMaterialCard extends StatelessWidget {
  const SuccessByMaterialCard({super.key, required this.data});

  final StatsComputed data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final entries = data.byMaterial.entries.toList()
      ..sort((a, b) => b.value.successRate.compareTo(a.value.successRate));
    return SectionCard(
      icon: Icons.task_alt,
      title: l10n.statsSuccessByMaterial,
      child: BarList(
        motionId: 'success_by_material',
        rows: [
          for (final e in entries)
            (
              label: e.key,
              value: '${e.value.successRate.round()}% (${e.value.prints})',
              fraction: e.value.successRate / 100,
              color: t.accentGreen,
            ),
        ],
      ),
    );
  }
}

// ── Color Distribution (donut of actual colors) ──────────────────────────

class ColorDistributionCard extends StatelessWidget {
  const ColorDistributionCard({super.key, required this.data});

  final StatsComputed data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final entries = data.gramsByColor.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (entries.isEmpty) {
      return SectionCard(
        icon: Icons.palette_outlined,
        title: l10n.statsColorDistribution,
        child: SizedBox(
          height: DashSize.d48,
          child: Center(
            child: Text(
              l10n.statsEmpty,
              style: TextStyle(
                fontFamily: DashTokens.fontUi,
                color: t.textSecondary,
              ),
            ),
          ),
        ),
      );
    }
    final total = entries.fold<double>(0, (s, e) => s + e.value);
    final top = entries.take(8).toList();
    final moreCount = entries.length - top.length;

    // Colours under this share are drawn as one neutral slice instead of
    // individually. At 16 colours the tail lands at one or two pixels a piece,
    // which reads as noise on the ring and as banding between neighbours —
    // and the legend never named them anyway (it stops at eight, with the
    // "+N more" line below). Grouping keeps every proportion honest while
    // leaving the ring legible.
    const sliverShare = 0.02;
    final sliverTotal = entries
        .where((e) => e.value / total < sliverShare)
        .fold<double>(0, (s, e) => s + e.value);
    final drawn = entries.where((e) => e.value / total >= sliverShare);

    return SectionCard(
      icon: Icons.palette_outlined,
      title: l10n.statsColorDistribution,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The percentages are shares of filament *mass*, which nothing on the
          // card said — leaving the reader to guess between mass, print count
          // and time, all three of which this screen also reports.
          Padding(
            padding: const EdgeInsets.only(bottom: DashSpace.md),
            child: Text(l10n.statsColorShareHint, style: t.microSoft),
          ),
          Row(
            children: [
              SizedBox(
                width: DashSize.d128,
                height: DashSize.d128,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    StatsRevealIn(
                      id: 'colors',
                      reveal: StatsReveal.clockwise,
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 1,
                          // Wide enough that the readout below fits inside the
                          // hole; the ring keeps its 20 dp thickness (40+20 = 60,
                          // inside the 64 half-extent).
                          centerSpaceRadius: DashSize.d40,
                          sections: [
                            for (final e in drawn)
                              PieChartSectionData(
                                value: e.value,
                                color: colorFromHex(e.key) ?? t.textTertiary,
                                radius: DashSize.d20,
                                showTitle: false,
                              ),
                            if (sliverTotal > 0)
                              PieChartSectionData(
                                value: sliverTotal,
                                color: t.textTertiary,
                                radius: DashSize.d20,
                                showTitle: false,
                              ),
                          ],
                        ),
                        duration: DashMotion.of(context, DashMotion.value),
                        curve: DashMotion.curve,
                      ),
                    ),
                    // Bounded to the square that fits inside the hole
                    // (side = r·√2 ≈ 56 for r = 40) and scaled down rather than
                    // overflowing, so a long total like "10.24 kg" can never
                    // paint over the ring the way it used to.
                    SizedBox(
                      width: DashSize.d56,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(fmtGrams(total), style: t.monoValue),
                            Text(
                              l10n.statsColorsCount(entries.length),
                              style: t.microSoft,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: DashSpace.lg),
              Expanded(
                child: Wrap(
                  spacing: DashSpace.sm,
                  runSpacing: DashSpace.sm,
                  children: [
                    for (final e in top)
                      _ColorChip(
                        color: colorFromHex(e.key) ?? t.textTertiary,
                        label: '${(e.value / total * 100).round()}%',
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (moreCount > 0)
            Padding(
              padding: const EdgeInsets.only(top: DashSpace.md),
              child: Text(l10n.statsMoreCount(moreCount), style: t.microSoft),
            ),
        ],
      ),
    );
  }
}

/// Color swatch + percentage label (readable, with border for white/black).
class _ColorChip extends StatelessWidget {
  const _ColorChip({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DashSpace.sm,
        vertical: DashSpace.xs,
      ),
      decoration: t.subCardBox(DashRadius.xl),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: DashSize.d16,
            height: DashSize.d16,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(DashRadius.xs),
              border: Border.all(color: t.cardBorder),
            ),
          ),
          const SizedBox(width: DashSpace.sm),
          Text(label, style: t.monoLabel.copyWith(color: t.textPrimary)),
        ],
      ),
    );
  }
}

// ── Bar histograms (duration / habits / time of day) ──────────────────

/// Shared bar chart with X-axis labels.
///
/// The bars draw themselves once, the first time the card is built: one after
/// another from the left, over the same 0.9 s as the lines and rings. When the
/// values change (another metric, another range) the old bars fall to the
/// baseline, the axis changes on the empty chart, and the new bars grow in the
/// same wave. Drawn here and not by `fl_chart`, which would slide every bar
/// while the axis numbers hop with its scale.
class _BarHistogram extends StatefulWidget {
  const _BarHistogram({
    required this.id,
    required this.values,
    required this.labels,
    this.everyLabel = 1,
  });

  /// Names this chart for [StatsMotion]: only its first showing is drawn.
  final String id;
  final List<double> values;
  final List<String> labels;

  /// Show X-axis label every [everyLabel] bar (spacing).
  final int everyLabel;

  @override
  State<_BarHistogram> createState() => _BarHistogramState();
}

class _BarHistogramState extends State<_BarHistogram>
    with TickerProviderStateMixin {
  /// The old bars falling to the baseline.
  static const _fallDuration = Duration(milliseconds: 200);

  /// The share of the wave one bar takes to grow ([DashMotion.value] of it).
  static final _barShare =
      DashMotion.value.inMilliseconds / StatsRevealIn.duration.inMilliseconds;

  late final AnimationController _grow;
  late final AnimationController _fall;
  late final bool _play;
  bool _started = false;

  /// The values that stand, or are growing, on the chart.
  late List<double> _rest;

  /// While the old bars fall: their heights when the fall began, and the top of
  /// the axis they stood on. Null the rest of the time.
  List<double>? _falling;
  double _fallingTop = 1;

  @override
  void initState() {
    super.initState();
    _rest = widget.values;
    _grow = AnimationController(vsync: this, duration: StatsRevealIn.duration);
    _fall = AnimationController(vsync: this, duration: _fallDuration)
      ..addStatusListener((status) {
        if (status != AnimationStatus.completed) return;
        _falling = null;
        _grow.forward(from: 0);
      });
    _play = StatsMotion.of(context).claim(widget.id);
  }

  // The system setting is read from the context, which `initState` may not do.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = DashMotion.reduced(context);
    if (_started) {
      // Turned on mid-run: stand at the values now.
      if (reduced) _settle();
      return;
    }
    _started = true;
    if (_play && !reduced) {
      _grow.forward();
    } else {
      _grow.value = 1;
    }
  }

  @override
  void didUpdateWidget(_BarHistogram old) {
    super.didUpdateWidget(old);
    if (listEquals(widget.values, _rest)) return;
    if (DashMotion.reduced(context)) {
      _rest = widget.values;
      _settle();
      return;
    }
    // Whatever is drawn now falls, so a change in the middle of a growth or of
    // a fall does not jump.
    final (heights, top) = _drawn();
    _falling = heights;
    _fallingTop = top;
    _rest = widget.values;
    _grow.stop();
    _fall.forward(from: 0);
  }

  void _settle() {
    _fall.stop();
    _falling = null;
    _grow.value = 1;
  }

  @override
  void dispose() {
    _grow.dispose();
    _fall.dispose();
    super.dispose();
  }

  static double _topOf(List<double> values) =>
      values.fold<double>(1, math.max) * 1.2;

  /// The heights to draw now, and the top of the axis they are drawn on.
  (List<double>, double) _drawn() {
    final falling = _falling;
    if (falling != null) {
      final left = 1 - DashMotion.curve.transform(_fall.value);
      return ([for (final h in falling) h * left], _fallingTop);
    }
    final n = _rest.length;
    return (
      [for (var i = 0; i < n; i++) _rest[i] * _grown(i, n)],
      _topOf(_rest),
    );
  }

  /// How far bar [i] of [n] has grown: each starts a little after the last.
  double _grown(int i, int n) {
    final wave = _grow.value;
    if (wave >= 1) return 1;
    final start = n > 1 ? i * (1 - _barShare) / (n - 1) : 0.0;
    return DashMotion.curve.transform(
      ((wave - start) / _barShare).clamp(0.0, 1.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final axisStyle = t.monoMicro;
    final labels = widget.labels;
    final everyLabel = widget.everyLabel;
    return SizedBox(
      height: DashSize.d160,
      child: AnimatedBuilder(
        animation: Listenable.merge([_grow, _fall]),
        builder: (context, _) {
          final (heights, top) = _drawn();
          return BarChart(
            duration: Duration.zero,
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: top,
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              barTouchData: BarTouchData(enabled: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: DashSize.d32,
                    getTitlesWidget: (v, meta) => v == meta.max
                        ? const SizedBox.shrink()
                        : Text(v.toInt().toString(), style: axisStyle),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: DashSize.d24,
                    getTitlesWidget: (v, meta) {
                      final i = v.round();
                      if (i < 0 || i >= labels.length) {
                        return const SizedBox.shrink();
                      }
                      if (i % everyLabel != 0) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: DashSpace.xs),
                        child: Text(labels[i], style: axisStyle),
                      );
                    },
                  ),
                ),
              ),
              barGroups: [
                for (var i = 0; i < heights.length; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: heights[i],
                        color: t.accentGreen,
                        width: DashSize.d12,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(DashRadius.xs),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class DurationHistogramCard extends StatelessWidget {
  const DurationHistogramCard({super.key, required this.data});

  final StatsComputed data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SectionCard(
      icon: Icons.timelapse,
      title: l10n.statsPrintDuration,
      child: _BarHistogram(
        id: 'duration_histogram',
        values: data.durationBuckets.map((e) => e.toDouble()).toList(),
        labels: durationBucketLabels,
      ),
    );
  }
}

class HabitsCard extends StatefulWidget {
  const HabitsCard({super.key, required this.data, required this.fmt});

  final StatsComputed data;
  final DateTimeFormats fmt;

  @override
  State<HabitsCard> createState() => _HabitsCardState();
}

class _HabitsCardState extends State<HabitsCard> {
  StatMetric _metric = StatMetric.weight;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final labels = widget.fmt.shortWeekdaysMondayFirst;
    return SectionCard(
      icon: Icons.event_repeat_outlined,
      title: l10n.statsPrintHabits,
      stackAction: true,
      action: MetricToggle(
        value: _metric,
        onChanged: (m) => setState(() => _metric = m),
      ),
      child: _BarHistogram(
        id: 'habits_histogram',
        values: [
          for (final b in widget.data.byWeekday) _metric.of(b).toDouble(),
        ],
        labels: labels,
      ),
    );
  }
}

class TimeOfDayCard extends StatelessWidget {
  const TimeOfDayCard({super.key, required this.data, required this.fmt});

  final StatsComputed data;
  final DateTimeFormats fmt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SectionCard(
      icon: Icons.schedule,
      title: l10n.statsPrintTimeOfDay,
      child: _BarHistogram(
        id: 'time_of_day_histogram',
        values: data.byHour.map((e) => e.toDouble()).toList(),
        labels: [
          for (var h = 0; h < 24; h++) h % 6 == 0 ? fmt.hourOfDay(h) : '',
        ],
        everyLabel: 6,
      ),
    );
  }
}
